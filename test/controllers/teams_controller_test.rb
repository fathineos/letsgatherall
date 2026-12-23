require "test_helper"

class TeamsControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  setup do
    @event = events(:one)
    @event.invite("5551234567, anna@example.org", inviter: users(:one))
    @sms, @anna = @event.invitations.where.not(id: invitations(:one)).order(:id).to_a
  end

  test "requires authentication" do
    assert_no_difference "Team.count" do
      post event_teams_path(@event), params: { name: "Friends", invitation_ids: [ @anna.id ] }
    end
    assert_redirected_to new_session_path
  end

  test "saves the ticked invitees, keeping how each was invited" do
    sign_in_as users(:one)

    assert_difference "Team.count", 1 do
      post event_teams_path(@event), params: { name: " Football friends ", invitation_ids: [ @sms.id, @anna.id ] }
    end

    assert_redirected_to edit_event_path(@event, tab: "invitees")
    assert_equal "Created team Football friends with 2 people. Type its name in Add an invitee to invite them all.", flash[:notice]
    team = users(:one).teams.sole
    assert_equal [ "5551234567", "anna@example.org" ], team.contacts
  end

  test "reports a missing name, a duplicate name or nobody ticked" do
    sign_in_as users(:one)
    post event_teams_path(@event), params: { name: "Friends", invitation_ids: [ @anna.id ] }

    assert_no_difference "Team.count" do
      post event_teams_path(@event), params: { name: "", invitation_ids: [ @anna.id ] }
      assert_match "name can't be blank", flash[:alert]
      post event_teams_path(@event), params: { name: "friends", invitation_ids: [ @anna.id ] }
      assert_match "name has already been taken", flash[:alert]
      post event_teams_path(@event), params: { name: "Nobody" }
      assert_match "need at least one person", flash[:alert]
    end
  end

  test "only invitees of the event can be added, and only to your own events" do
    sign_in_as users(:one)
    post event_teams_path(@event), params: { name: "Sneaky", invitation_ids: [ invitations(:two).id ] }
    assert_match "need at least one person", flash[:alert]

    post event_teams_path(events(:two)), params: { name: "Theirs", invitation_ids: [ invitations(:two).id ] }
    assert_response :not_found
  end

  test "typing a team's name invites its members, alongside other entries" do
    sign_in_as users(:one)
    post event_teams_path(@event), params: { name: "Football friends", invitation_ids: [ @sms.id, @anna.id ] }
    other = users(:one).created_events.create!(name: "Rematch", starts_at: 1.week.from_now)

    assert_enqueued_emails 2 do
      assert_difference -> { other.invitations.count }, 3 do
        post event_invitations_path(other), params: { emails: "football FRIENDS, new@example.com" }
      end
    end

    assert_equal "Added 3 invitees.", flash[:notice]
    assert_equal [ [ "5551234567", "sms" ], [ "anna@example.org", "email" ], [ "new@example.com", "email" ] ],
                 other.invitations.order(:id).map { [ _1.invitee.contact, _1.channel ] }

    post event_invitations_path(other), params: { emails: "Football friends" }
    assert_equal "Already invited: 5551234567 and anna@example.org.", flash[:alert]
  end

  test "someone else's team name is just invalid text" do
    users(:two).teams.create!(name: "Theirs", team_memberships: [ TeamMembership.new(user: users(:one)) ])
    sign_in_as users(:one)

    assert_no_difference "Invitation.count" do
      post event_invitations_path(@event), params: { emails: "Theirs" }
    end
    assert_match "Not valid email addresses or 10-digit phone numbers: theirs.", flash[:alert]
  end

  test "search suggests your teams first" do
    sign_in_as users(:one)
    post event_teams_path(@event), params: { name: "Football friends", invitation_ids: [ @sms.id, @anna.id ] }
    users(:two).teams.create!(name: "Football club", team_memberships: [ TeamMembership.new(user: users(:one)) ])

    get event_invitee_search_path(@event), params: { q: "foot" }
    assert_equal [ { "team" => "Football friends", "size" => 2 } ], response.parsed_body
  end

  test "the Invitees tab offers Create team with every invitee ticked" do
    sign_in_as users(:one)
    get edit_event_path(@event, tab: "invitees")

    assert_select "button[data-bs-target='#create-team']", /Create team/
    assert_select "#create-team form[action=?]", event_teams_path(@event) do
      assert_select "input[name=name][required]"
      assert_select "input[type=checkbox][name='invitation_ids[]'][checked]", 3
    end

    @event.invitations.destroy_all
    get edit_event_path(@event, tab: "invitees")
    assert_select "#create-team", 0
  end
end

require "test_helper"

class RsvpsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @event = Event.create!(name: "Picnic", location: "Park", starts_at: 2.days.from_now, creator: users(:one))
    @event.invite("anna@example.com", inviter: users(:one))
    @invitation = @event.invitations.sole
  end

  test "show works without signing in" do
    get rsvp_path(@invitation.token)

    assert_response :success
    assert_select "h1", "Can you make it to the Picnic?"
    assert_select "#current-response", /haven't responded/
    assert_select "button.btn-outline-primary[name=status]", 3
  end

  test "opening an emailed answer link saves the response" do
    freeze_time
    get rsvp_path(@invitation.token, answer: "tentative")

    assert_redirected_to rsvp_path(@invitation.token)
    assert_equal [ "tentative", Time.current ], @invitation.reload.values_at(:status, :responded_at)

    follow_redirect!
    assert_select ".alert-success", /response is saved/
    assert_select "button.btn-primary[name=status][value=tentative]", "Maybe"
  end

  test "an emailed answer link changes the response but keeps the note" do
    @invitation.respond("no", reasoning: "Out of town")
    get rsvp_path(@invitation.token, answer: "yes")

    assert_equal [ "yes", "Out of town" ], @invitation.reload.values_at(:status, :reasoning)
  end

  test "an emailed link with an unknown answer saves nothing" do
    get rsvp_path(@invitation.token, answer: "perhaps")

    assert_equal "Choose Yes, No or Maybe.", flash[:alert]
    assert_nil @invitation.reload.status
  end

  test "show highlights the saved response" do
    @invitation.respond("tentative")
    get rsvp_path(@invitation.token)

    assert_select "#current-response", /Maybe/
    assert_select "button.btn-primary[value=tentative]", "Maybe"
  end

  test "show with an unknown token is not found" do
    get rsvp_path("nope")
    assert_response :not_found
  end

  test "update saves the response and note" do
    freeze_time
    patch rsvp_path(@invitation.token), params: { status: "no", reasoning: "Out of town" }

    assert_redirected_to rsvp_path(@invitation.token)
    assert_match "response is saved", flash[:notice]
    assert_equal [ "no", "Out of town", Time.current ], @invitation.reload.values_at(:status, :reasoning, :responded_at)
  end

  test "update lets the invitee change their mind" do
    @invitation.respond("no", reasoning: "Out of town")
    patch rsvp_path(@invitation.token), params: { status: "yes", reasoning: "" }

    assert_equal [ "yes", nil ], @invitation.reload.values_at(:status, :reasoning)
  end

  test "update rejects an unknown answer" do
    patch rsvp_path(@invitation.token), params: { status: "perhaps" }

    assert_equal "Choose Yes, No or Maybe.", flash[:alert]
    assert_nil @invitation.reload.status
  end

  test "update is closed once the event has ended" do
    @event.update!(starts_at: 1.hour.ago)
    patch rsvp_path(@invitation.token), params: { status: "yes" }

    assert_equal "This event has already ended.", flash[:alert]

    get rsvp_path(@invitation.token, answer: "yes")
    assert_equal "This event has already ended.", flash[:alert]
    assert_nil @invitation.reload.status

    get rsvp_path(@invitation.token)
    assert_select "form", 0
  end

  test "answers are refused after the response deadline" do
    @event.update!(respond_by: 1.day.from_now)

    travel_to 1.day.from_now + 1.minute do
      get rsvp_path(@invitation.token)
      assert_select "button[name=status]", 0
      assert_select "p", /deadline to respond has passed/

      get rsvp_path(@invitation.token, answer: "yes")
      assert_redirected_to rsvp_path(@invitation.token)
      patch rsvp_path(@invitation.token), params: { status: "yes" }
      assert_nil @invitation.reload.status
    end
  end

  test "answers are accepted before the response deadline" do
    @event.update!(respond_by: 1.day.from_now)

    patch rsvp_path(@invitation.token), params: { status: "yes" }
    assert_equal "yes", @invitation.reload.status
  end
end

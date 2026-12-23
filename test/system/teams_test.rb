require "application_system_test_case"

class TeamsTest < ApplicationSystemTestCase
  setup do
    @event = events(:one)
    @event.invite("5551234567, anna@example.org", inviter: users(:one))
    sign_in_as users(:one)
  end

  test "create a team from invitees, then invite it by name in another event" do
    visit edit_event_path(@event, tab: "invitees")
    click_button "Create team"

    within "#create-team" do
      fill_in "Team name", with: "Football friends"
      uncheck "Invitee Two invitee@example.com"
      click_button "Create team"
    end
    assert_text "Created team Football friends with 2 people."

    other = users(:one).created_events.create!(name: "Rematch", starts_at: 1.week.from_now)
    visit edit_event_path(other, tab: "invitees")
    find_field("emails").send_keys "footb"
    find("#invitee-suggestions [role=option]", text: "Football friends").click

    assert_field "emails", with: "Football friends"
    click_button "Add"
    assert_text "Added 2 invitees."
    within("#invitations") { assert_text "5551234567"; assert_text "anna@example.org" }
  end
end

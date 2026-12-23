require "application_system_test_case"

class MessagesTest < ApplicationSystemTestCase
  setup do
    @event = events(:one)
    @event.invite("5551234567", inviter: users(:one))
    sign_in_as users(:one)
    visit edit_event_path(@event, tab: "invitees")
  end

  def to_field = find_field("To")
  def chips = find("[data-recipient-picker-target=chips]")

  test "To starts as All and sends to everyone" do
    assert_field "To", with: "All"
    fill_in "Message", with: "Hello all"
    accept_confirm("Send this message?") { click_button "Send message" }

    assert_text "Message sent to 2 invitees."
  end

  test "typing over All and pressing Enter picks one invitee" do
    to_field.click
    to_field.send_keys "555"

    assert_selector "#recipient-options [role=option]", text: "5551234567"
    assert_no_selector "#recipient-options [role=option]", text: "Invitee Two"
    to_field.send_keys :enter

    assert_selector "[data-recipient-picker-target=chips] .badge", text: "5551234567"
    assert_field "To", with: ""
    fill_in "Message", with: "Only you"
    accept_confirm { click_button "Send message" }

    assert_text "Message sent to 1 invitee."
  end

  test "Not responded can be picked from the list" do
    to_field.click
    to_field.send_keys "not"
    find("#recipient-options [role=option]", text: "Not responded").click

    assert_selector "[data-recipient-picker-target=chips] .badge", text: "Not responded"
    fill_in "Message", with: "Please answer"
    accept_confirm { click_button "Send message" }

    assert_text "Message sent to 1 invitee."
  end

  test "picking with the mouse, and removing the last pick goes back to All" do
    to_field.click
    to_field.send_keys "invitee"
    find("#recipient-options [role=option]", text: "Invitee Two").click

    assert_selector "[data-recipient-picker-target=chips] .badge", text: "Invitee Two"
    to_field.send_keys "inv"
    assert_no_selector "#recipient-options [role=option]", text: "Invitee Two"

    to_field.send_keys [ :control, "a" ], :backspace
    find("button[aria-label='Remove Invitee Two']").click
    assert_no_selector "[data-recipient-picker-target=chips] .badge"
    find("h2", text: "Send a message").click
    assert_field "To", with: "All"
  end

  test "a name typed without picking anyone is refused before anything is sent" do
    to_field.click
    to_field.send_keys "nobody"
    fill_in "Message", with: "Hello"
    click_button "Send message"

    assert_equal "Pick someone from the list, or type All.", evaluate_script("document.getElementById('recipients').validationMessage")
    assert_no_text "Message sent"
    assert_current_path edit_event_path(@event, tab: "invitees")
  end
end

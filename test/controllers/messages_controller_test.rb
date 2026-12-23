require "test_helper"

class MessagesControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper
  include ActiveJob::TestHelper

  setup do
    @event = events(:one)
    @email_invitation = invitations(:one)
    @event.invite("5551234567", inviter: users(:one))
    @sms_invitation = @event.invitations.via_sms.sole
    Sms.adapter.deliveries.clear
  end

  def send_message(event: @event, **params)
    perform_enqueued_jobs { post event_messages_path(event), params: params }
  end

  test "requires authentication" do
    send_message(text: "Hello", recipients: "All")

    assert_redirected_to new_session_path
    assert_empty ActionMailer::Base.deliveries
  end

  test "All sends to every invitee over their own channel" do
    sign_in_as users(:one)
    send_message(text: "Bring your boots!", recipients: "All")

    assert_redirected_to edit_event_path(@event, tab: "invitees")
    assert_equal "Message sent to 2 invitees.", flash[:notice]

    mail = ActionMailer::Base.deliveries.sole
    assert_equal [ "invitee@example.com" ], mail.to
    assert_equal [ users(:one).email ], mail.reply_to
    assert_equal "A message about Birthday Party", mail.subject
    assert_includes mail.text_part.body.to_s, "Creator One sent a message about Birthday Party:\n\nBring your boots!"
    assert_includes mail.text_part.body.to_s, "http://example.com/rsvps/#{@email_invitation.token}"

    assert_equal [ { to: "5551234567", body: "Birthday Party: Bring your boots!" } ], Sms.adapter.deliveries
  end

  test "an empty To field also means everyone" do
    sign_in_as users(:one)
    send_message(text: "Hello", recipients: " ")

    assert_equal "Message sent to 2 invitees.", flash[:notice]
  end

  test "picked invitees are the only ones messaged" do
    sign_in_as users(:one)
    send_message(text: "Can you bring a ball?", recipients: "", invitation_ids: [ @sms_invitation.id ])

    assert_equal "Message sent to 1 invitee.", flash[:notice]
    assert_empty ActionMailer::Base.deliveries
    assert_equal [ "5551234567" ], Sms.adapter.deliveries.map { _1[:to] }
  end

  test "Not responded goes to whoever hasn't answered when it is sent" do
    sign_in_as users(:one)
    send_message(text: "Please answer", recipients: "", groups: [ "not_responded" ])

    assert_equal "Message sent to 1 invitee.", flash[:notice]
    assert_empty ActionMailer::Base.deliveries
    assert_equal [ "5551234567" ], Sms.adapter.deliveries.map { _1[:to] }
  end

  test "Not responded can be combined with picked invitees" do
    sign_in_as users(:one)
    send_message(text: "Hello", groups: [ "not_responded" ], invitation_ids: [ @email_invitation.id ])

    assert_equal "Message sent to 2 invitees.", flash[:notice]
  end

  test "Not responded when everyone has answered sends nothing" do
    sign_in_as users(:one)
    @sms_invitation.respond("no")
    send_message(text: "Hello", groups: [ "not_responded" ])

    assert_equal "There is nobody to send it to.", flash[:alert]
    assert_empty Sms.adapter.deliveries
  end

  test "unknown groups are ignored" do
    sign_in_as users(:one)
    send_message(text: "Hello", groups: [ "everyone_ever" ], recipients: "")

    assert_equal "Message sent to 2 invitees.", flash[:notice]
  end

  test "invitations of another event can't be picked" do
    sign_in_as users(:one)
    send_message(text: "Hello", invitation_ids: [ invitations(:two).id ])

    assert_equal "There is nobody to send it to.", flash[:alert]
    assert_empty ActionMailer::Base.deliveries
  end

  test "a name typed without picking anyone sends nothing and keeps the message" do
    sign_in_as users(:one)
    send_message(text: "Only for Anna", recipients: "Anna")

    assert_equal "Choose who to send it to from the list, or leave All.", flash[:alert]
    assert_empty ActionMailer::Base.deliveries
    assert_empty Sms.adapter.deliveries

    follow_redirect!
    assert_select "#message-form textarea[name=text]", "Only for Anna"
  end

  test "the message must be there and not too long" do
    sign_in_as users(:one)

    send_message(text: "  ", recipients: "All")
    assert_equal "Write a message to send.", flash[:alert]

    send_message(text: "x" * 301, recipients: "All")
    assert_equal "The message is too long (301 characters, at most 300).", flash[:alert]
    assert_empty ActionMailer::Base.deliveries
  end

  test "the email shows the text as written, not as HTML" do
    sign_in_as users(:one)
    send_message(text: "<b>Bold</b> plan\nSecond line", recipients: "All")

    html = ActionMailer::Base.deliveries.sole.html_part.body.to_s
    assert_includes html, "&lt;b&gt;Bold&lt;/b&gt; plan\n<br />Second line"
  end

  test "an administrator can send messages, anyone else can't" do
    maya = User.register(name: "Maya", username: "maya_l", email: "maya@example.org",
                         password: "password123", password_confirmation: "password123")
    @event.event_administrations.create!(user: maya)
    sign_in_as maya

    send_message(text: "From Maya", recipients: "All")
    assert_equal "Message sent to 2 invitees.", flash[:notice]
    assert_equal [ "maya@example.org" ], ActionMailer::Base.deliveries.sole.reply_to
    assert_includes ActionMailer::Base.deliveries.sole.text_part.body.to_s, "Maya sent a message"

    send_message(text: "Not mine", recipients: "All", event: events(:two))
    assert_response :not_found
  end

  test "the Invitees tab has the form with All filled in and every invitee to pick from" do
    sign_in_as users(:one)
    get edit_event_path(@event, tab: "invitees")

    assert_select "#invitees-pane #message-form[action=?]", event_messages_path(@event) do
      assert_select "input[name=recipients][value=All]"
      assert_select "[data-recipient-picker-target=option]", 3
      assert_select "[data-recipient-picker-target=option][data-group=not_responded]", /Not responded\s+\(1 invitee right now\)/
      assert_select "[data-recipient-picker-target=option][data-id=?]", @sms_invitation.id.to_s, /5551234567/
      assert_select "textarea[name=text][maxlength='300'][required]"
    end
  end

  test "there is no message form without invitees" do
    sign_in_as users(:one)
    @event.invitations.destroy_all
    get edit_event_path(@event, tab: "invitees")

    assert_select "#message-form", 0
  end
end

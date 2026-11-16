require "test_helper"

class EventMailerTest < ActionMailer::TestCase
  setup { @invitation = invitations(:one) }

  test "invitation goes to the invitee with replies to the inviter" do
    mail = EventMailer.invitation(@invitation)

    assert_equal [ "invitee@example.com" ], mail.to
    assert_equal [ "creator@example.com" ], mail.reply_to
    assert_equal "You're invited to Birthday Party", mail.subject
    [ mail.html_part, mail.text_part ].each do |part|
      assert_includes part.body.to_s, "Creator One invited you to"
      assert_includes part.body.to_s, "Community Hall"
      assert_includes part.body.to_s, "A fun event"
    end
  end

  test "reminder asks for a response" do
    mail = EventMailer.reminder(@invitation)

    assert_equal [ "invitee@example.com" ], mail.to
    assert_equal "Reminder: can you make it to Birthday Party?", mail.subject
    assert_includes mail.text_part.body.to_s, "Creator One is still waiting to hear"
  end
end

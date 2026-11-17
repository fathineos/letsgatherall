require "test_helper"

class EventMailerTest < ActionMailer::TestCase
  setup { @invitation = invitations(:one) }

  test "invitation goes to the invitee with replies to the inviter" do
    mail = EventMailer.invitation(@invitation)

    assert_equal [ "invitee@example.com" ], mail.to
    assert_equal [ "creator@example.com" ], mail.reply_to
    assert_equal "You're invited to Birthday Party", mail.subject
  end

  test "reminder has its own subject" do
    assert_equal "Reminder: can you make it to Birthday Party?", EventMailer.reminder(@invitation).subject
  end

  test "both emails ask the question and link each answer to the RSVP page" do
    %i[ invitation reminder ].each do |email|
      mail = EventMailer.public_send(email, @invitation)

      assert_includes mail.text_part.body.to_s, "Can you make it to the Birthday Party?"
      assert_includes mail.text_part.body.to_s, "Where: Community Hall"
      assert_includes mail.text_part.body.to_s, "When: October 01, 2026 21:00"
      assert_includes mail.text_part.body.to_s, "Maybe: http://example.com/rsvps/token_one?answer=tentative"

      html = Nokogiri::HTML5(mail.html_part.body.to_s)
      assert_equal %w[ Yes No Maybe ], html.css("a").map(&:text)
      assert_equal "http://example.com/rsvps/token_one?answer=yes", html.at_css("a")[:href]
    end
  end

  test "leaves out the location when the event has none" do
    @invitation.event.update!(location: "")
    mail = EventMailer.invitation(@invitation)

    assert_not_includes mail.text_part.body.to_s, "Where"
    assert_not_includes mail.html_part.body.to_s, "Where"
  end

  test "minimum emails tell invitees whether the event is happening" do
    @invitation.event.update!(min_accepted: 1)

    reached = EventMailer.minimum_reached(@invitation)
    assert_equal [ "invitee@example.com" ], reached.to
    assert_equal "Birthday Party is happening!", reached.subject
    assert_includes reached.text_part.body.to_s, "1 of the 1 needed have accepted"

    lost = EventMailer.minimum_lost(@invitation)
    assert_equal "Birthday Party no longer has enough people", lost.subject
    assert_includes lost.html_part.body.to_s, "rsvps/token_one"
  end

  test "cancelled email explains why the event won't happen" do
    @invitation.event.update!(min_accepted: 3)
    mail = EventMailer.cancelled(@invitation)

    assert_equal "Birthday Party is cancelled", mail.subject
    assert_equal [ "invitee@example.com" ], mail.to
    assert_includes mail.text_part.body.to_s, "only 1 of the 3 people needed said yes"
  end

  test "invitation and reminder show the response deadline when there is one" do
    %i[ invitation reminder ].each do |email|
      assert_not_includes EventMailer.public_send(email, @invitation).text_part.body.to_s, "respond by"
    end

    @invitation.event.update_column(:respond_by, Time.zone.local(2026, 9, 28, 12))
    %i[ invitation reminder ].each do |email|
      mail = EventMailer.public_send(email, @invitation)
      assert_includes mail.text_part.body.to_s, "Please respond by: September 28, 2026 12:00"
      assert_includes mail.html_part.body.to_s, "September 28, 2026 12:00"
    end
  end

  test "the last reminder says so" do
    regular = EventMailer.reminder(@invitation)
    assert_equal "Reminder: can you make it to Birthday Party?", regular.subject
    assert_not_includes regular.text_part.body.to_s, "last reminder"

    last = EventMailer.reminder(@invitation, last: true)
    assert_equal "Last reminder: can you make it to Birthday Party?", last.subject
    assert_includes last.text_part.body.to_s, "This is the last reminder you will receive"
    assert_includes last.html_part.body.to_s, "This is the last reminder you will receive"
  end
end

require "test_helper"

class SmsMessageTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper
  include ActionMailer::TestHelper

  setup do
    @event = events(:one)
    @event.update!(min_accepted: 2)
    @invitation = @event.invitations.create!(invitee: User.create!(phone: "5551234567"), inviter: users(:one), channel: "sms")
  end

  test "invitation text names the event, details and the RSVP link" do
    body = SmsMessage.new(@invitation).invitation

    assert_includes body, "Creator One invited you to Birthday Party."
    assert_includes body, "Where: Community Hall."
    assert_includes body, "http://example.com/rsvps/#{@invitation.token}"
  end

  test "reminders and the other notifications have their own text" do
    message = SmsMessage.new(@invitation)

    assert_match(/\AReminder: can you make it/, message.reminder)
    assert_match(/\ALast reminder: can you make it/, message.reminder(last: true))
    assert_includes message.minimum_reached, "Birthday Party is happening!"
    assert_includes message.minimum_lost, "no longer has enough people"
    assert_includes message.cancelled, "Birthday Party is cancelled"
  end

  test "notify sends over the invitee's channel" do
    assert_no_enqueued_emails { perform_enqueued_jobs { @invitation.notify(:cancelled) } }

    delivery = Sms.adapter.deliveries.sole
    assert_equal "5551234567", delivery[:to]
    assert_includes delivery[:body], "cancelled"
  end

  test "email invitations still go out as emails" do
    email_invitation = invitations(:one)

    assert_enqueued_emails(1) { email_invitation.notify(:cancelled) }
    assert_empty Sms.adapter.deliveries
  end

  test "an sms invitation needs a phone number and an email one an email address" do
    assert_not Invitation.new(event: @event, inviter: users(:one), invitee: users(:two), channel: "sms").valid?
    assert_not Invitation.new(event: @event, inviter: users(:one), invitee: User.new(phone: "5550001111"), channel: "email").valid?
  end
end

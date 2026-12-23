require "test_helper"

class SmsMessageTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper
  include ActionMailer::TestHelper

  setup do
    @event = events(:one)
    @event.update!(min_accepted: 2)
    @invitation = @event.invitations.create!(invitee: User.create!(phone: "5551234567"), inviter: users(:one), channel: "sms")
  end

  test "invitation text names the inviter, event, time, place and RSVP link" do
    body = SmsMessage.new(@invitation).invitation

    assert_equal "Creator One invites you: Birthday Party, 1/10 21:00, Community Hall. RSVP: http://example.com/rsvps/#{@invitation.token}", body
  end

  test "reminders and the other notifications have their own text" do
    message = SmsMessage.new(@invitation)

    assert_match(/\AReminder: Birthday Party, /, message.reminder)
    assert_match(/\ALast reminder: Birthday Party, /, message.reminder(last: true))
    assert_includes message.minimum_reached, "Birthday Party is on, 1/10 21:00!"
    assert_includes message.minimum_lost, "Birthday Party: only 1/2 yes now."
    assert_equal "Birthday Party, 1/10 21:00, is cancelled: only 1/2 said yes.", message.cancelled
  end

  test "a free-text message is the event name and the text" do
    assert_equal "Birthday Party: See you at 6!", SmsMessage.new(@invitation).announcement(text: "See you at 6!", sender: users(:one))
  end

  test "every text fits in one SMS, even with long names" do
    @event.update!(name: "An extraordinarily long event name " * 3, location: "A very long location name " * 3,
                   starts_at: Time.zone.local(2026, 12, 31, 23, 59))
    @invitation.inviter.update!(name: "Maximiliana Wolfeschlegelstein")
    host = { host: "my-machine.example.test", protocol: "https", script_name: "/events" }
    link = Rails.application.routes.url_helpers.rsvp_url(@invitation.token, **host)
    message = SmsMessage.new(@invitation)

    [ message.invitation, message.reminder(last: true), message.minimum_reached, message.minimum_lost, message.cancelled ].each do |body|
      length = body.sub(%r{http\S+}, link).length
      assert_operator length, :<=, 160, body
    end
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

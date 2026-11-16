require "test_helper"

class SendRemindersJobTest < ActiveJob::TestCase
  include ActionMailer::TestHelper

  NOON = Time.zone.local(2027, 3, 10, 12)

  setup do
    travel_to NOON - 3.days
    @event = Event.create!(name: "Picnic", starts_at: NOON + 7.days, creator: users(:one),
                           notifications_repeat: true, notification_interval: 24)
    @event.invite("anna@example.com ben@example.com", inviter: users(:one))
    @anna, @ben = @event.invitations.order(:id).to_a
    travel_to NOON
  end

  test "reminds invitees who haven't responded and logs it" do
    @ben.update!(status: "yes")

    assert_enqueued_emails 1 do
      SendRemindersJob.perform_now
    end

    assert_enqueued_email_with EventMailer, :reminder, args: [ @anna ]
    assert_equal NOON, @event.last_emailed_at
    assert_equal [ @anna ], @event.notification_logs.where(notification_type: "reminder").map(&:invitation)
  end

  test "waits a full interval after the invitation and between reminders" do
    @event.invite("late@example.com", inviter: users(:one))

    assert_enqueued_emails(2) { SendRemindersJob.perform_now }

    travel_to NOON + 6.hours
    assert_no_enqueued_emails { SendRemindersJob.perform_now }

    travel_to NOON + 1.day
    assert_enqueued_emails(3) { SendRemindersJob.perform_now }
  end

  test "waits a full interval after a manual resend" do
    travel_to NOON - 2.hours
    @anna.send_invitation

    travel_to NOON
    assert_enqueued_emails(1) { SendRemindersJob.perform_now }
    assert_enqueued_email_with EventMailer, :reminder, args: [ @ben ]
  end

  test "sends nothing during the quiet hours" do
    travel_to NOON.change(hour: 22)

    assert_no_enqueued_emails { SendRemindersJob.perform_now }
  end

  test "skips events that don't repeat reminders or have started" do
    @event.update!(notifications_repeat: false)
    assert_no_enqueued_emails { SendRemindersJob.perform_now }

    @event.update!(notifications_repeat: true, starts_at: NOON - 1.hour)
    assert_no_enqueued_emails { SendRemindersJob.perform_now }
  end
end

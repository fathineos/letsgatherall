require "test_helper"

class NotifyCancellationsJobTest < ActiveJob::TestCase
  include ActionMailer::TestHelper

  NOON = Time.zone.local(2027, 3, 10, 12)

  setup do
    travel_to NOON - 3.days
    @event = Event.create!(name: "Picnic", starts_at: NOON + 7.days, creator: users(:one),
                           min_accepted: 2, respond_by: NOON - 1.day)
    @event.invite("anna@example.com ben@example.com", inviter: users(:one))
    @anna, @ben = @event.invitations.order(:id).to_a
    travel_to NOON
  end

  test "tells every invitee once when the deadline passes without enough yes answers" do
    @anna.update_column(:status, "yes")

    assert_enqueued_emails(2) { NotifyCancellationsJob.perform_now }
    assert_enqueued_email_with EventMailer, :cancelled, args: [ @anna ]
    assert_no_enqueued_emails { NotifyCancellationsJob.perform_now }
  end

  test "stays quiet when enough people said yes, before the deadline, or without a minimum" do
    @event.invitations.update_all(status: "yes")
    assert_no_enqueued_emails { NotifyCancellationsJob.perform_now }

    @event.invitations.update_all(status: nil)
    @event.update_column(:respond_by, NOON + 1.day)
    assert_no_enqueued_emails { NotifyCancellationsJob.perform_now }

    @event.update_columns(respond_by: NOON - 1.day, min_accepted: nil)
    assert_no_enqueued_emails { NotifyCancellationsJob.perform_now }
  end

  test "waits for the morning and skips events that have ended" do
    travel_to Time.zone.local(2027, 3, 10, 23)
    assert_no_enqueued_emails { NotifyCancellationsJob.perform_now }

    travel_to Time.zone.local(2027, 3, 11, 8)
    assert_enqueued_emails(2) { NotifyCancellationsJob.perform_now }

    other = Event.create!(name: "Old", starts_at: 2.days.from_now, min_accepted: 1)
    other.update_columns(respond_by: 1.day.ago, starts_at: 1.day.ago)
    assert_no_enqueued_emails { other.announce_cancellation }
  end
end

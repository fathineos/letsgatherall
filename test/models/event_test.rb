require "test_helper"

class EventTest < ActiveSupport::TestCase
  include ActionMailer::TestHelper
  test "can be created without a creator" do
    event = Event.new(name: "No Creator Event", location: "Somewhere", starts_at: 1.day.from_now)

    assert event.valid?
  end

  test "requires a name and a start time" do
    event = Event.new

    assert_not event.valid?
    assert event.errors[:name].any?
    assert event.errors[:starts_at].any?
  end

  test "duration must be a positive whole number when given" do
    event = Event.new(name: "Picnic", starts_at: 1.day.from_now)

    assert event.valid?
    [ 0, -5, 1.5 ].each do |duration|
      event.duration_minutes = duration
      assert_not event.valid?, "#{duration} should be invalid"
    end
  end

  test "survives when its creator is destroyed" do
    event = events(:one)

    event.creator.destroy

    assert_nil event.reload.creator_id
  end

  test "expires once its start time plus duration has passed" do
    event = Event.new(name: "Picnic", starts_at: Time.zone.local(2027, 5, 1, 12), duration_minutes: 60)

    travel_to(Time.zone.local(2027, 5, 1, 12, 30)) { assert_not event.expired? }
    travel_to(Time.zone.local(2027, 5, 1, 13, 1)) { assert event.expired? }

    event.duration_minutes = nil
    travel_to(Time.zone.local(2027, 5, 1, 12, 30)) { assert event.expired? }
  end

  test "with_response_counts counts invitees and responses" do
    event = events(:one)
    event.invite("a@example.com b@example.com c@example.com", inviter: users(:one))
    event.invitations.last(2).zip(%w[ no tentative ]) { |invitation, status| invitation.update!(status: status) }

    counted = Event.with_response_counts.find(event.id)

    assert_equal 4, counted.invitations_count
    assert_equal [ 1, 1, 1 ], [ counted.yes_count, counted.no_count, counted.tentative_count ]
  end

  test "reminder interval is entered as a value and unit and stored in hours" do
    event = Event.new(name: "Picnic", starts_at: 1.day.from_now, notifications_repeat: true,
                      notification_interval_value: "2", notification_interval_unit: "days")

    assert event.valid?
    assert_equal 48, event.notification_interval

    event.assign_attributes(notification_interval_value: "5", notification_interval_unit: "hours")
    assert event.valid?
    assert_equal 5, event.notification_interval
  end

  test "reminder interval reads back in the largest whole unit" do
    assert_equal [ 2, "days" ], Event.new(notification_interval: 48).then { |e| [ e.notification_interval_value, e.notification_interval_unit ] }
    assert_equal [ 36, "hours" ], Event.new(notification_interval: 36).then { |e| [ e.notification_interval_value, e.notification_interval_unit ] }
  end

  test "repeating reminders need a positive whole interval" do
    event = Event.new(name: "Picnic", starts_at: 1.day.from_now, notifications_repeat: true)
    assert_not event.valid?

    [ "", "0", "-1", "1.5", "abc" ].each do |value|
      event.notification_interval_value = value
      assert_not event.valid?, "#{value.inspect} should be invalid"
      assert_includes event.errors[:notification_interval], "must be a whole number greater than 0"
    end

    event.notifications_repeat = false
    assert event.valid?
  end

  test "minimum accepted is optional but must be a positive whole number" do
    event = events(:one)

    [ nil, 1, 5 ].each { |value| assert event.tap { _1.min_accepted = value }.valid? }
    [ 0, -1, 1.5 ].each { |value| assert_not event.tap { _1.min_accepted = value }.valid? }
  end

  test "response deadline is optional" do
    assert events(:one).tap { _1.respond_by = nil }.valid?
  end

  test "response deadline must be in the future and before the event starts" do
    travel_to Time.zone.local(2027, 5, 1, 9) do
      event = Event.new(name: "Picnic", starts_at: Time.zone.local(2027, 5, 3, 12))

      event.respond_by = Time.zone.local(2027, 5, 2)
      assert event.valid?

      event.respond_by = Time.zone.local(2027, 4, 30)
      assert_not event.valid?
      assert_includes event.errors[:respond_by], "must be in the future"

      event.respond_by = Time.zone.local(2027, 5, 3, 12)
      assert_not event.valid?
      assert_includes event.errors[:respond_by], "must be before the event starts"
    end
  end

  test "an event can still be edited after its deadline has passed" do
    event = Event.create!(name: "Picnic", starts_at: 3.days.from_now, respond_by: 1.day.from_now)

    travel_to 2.days.from_now do
      assert event.response_deadline_passed?
      assert event.update(name: "Big picnic")
    end
  end

  test "invite sends emails by email and phone numbers by sms" do
    event = events(:one)
    result = nil

    assert_enqueued_jobs 1, only: SendSmsJob do
      assert_enqueued_emails 1 do
        result = event.invite("anna@example.com (555)123-4567 12345", inviter: users(:one))
      end
    end

    assert_equal %w[ anna@example.com 5551234567 ], result.added
    assert_equal [ "12345" ], result.invalid
    assert_equal %w[ email sms ], event.invitations.order(:id).last(2).map(&:channel)
    assert_equal "5551234567", event.invitations.last.invitee.phone
  end

  test "inviting an existing user by phone reuses them and doesn't invite twice" do
    users(:two).update!(phone: "5557654321")
    event = events(:two)

    result = event.invite("5557654321", inviter: users(:two))
    assert_equal [ "5557654321" ], result.added
    assert event.invitations.find_by(invitee: users(:two)).via_sms?

    assert_equal [ "5557654321" ], event.invite("5557654321", inviter: users(:two)).already_invited
  end
end

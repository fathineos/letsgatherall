require "test_helper"

class EventTest < ActiveSupport::TestCase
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
end

require "test_helper"

class EventTest < ActiveSupport::TestCase
  test "can be created without a creator" do
    event = Event.new(name: "No Creator Event", location: "Somewhere")

    assert event.valid?
  end

  test "survives when its creator is destroyed" do
    event = events(:one)

    event.creator.destroy

    assert_nil event.reload.creator_id
  end
end

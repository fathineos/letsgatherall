require "test_helper"

class NotificationWindowTest < ActiveSupport::TestCase
  def at(hour, minute = 0, day: 10)
    Time.zone.local(2027, 3, day, hour, minute)
  end

  test "is open from 8am until just before 9pm" do
    assert NotificationWindow.open?(at(8))
    assert NotificationWindow.open?(at(14, 30))
    assert NotificationWindow.open?(at(20, 59))
  end

  test "is closed from 9pm until 8am" do
    assert_not NotificationWindow.open?(at(21))
    assert_not NotificationWindow.open?(at(23, 59))
    assert_not NotificationWindow.open?(at(0))
    assert_not NotificationWindow.open?(at(7, 59))
  end

  test "uses the application time zone, not the zone of the given time" do
    assert_not NotificationWindow.open?(at(7).utc)
    assert NotificationWindow.open?(at(8).utc)
  end

  test "next_open keeps a daytime moment as it is" do
    assert_equal at(14, 30), NotificationWindow.next_open(at(14, 30))
  end

  test "next_open moves an evening moment to 8am the next day" do
    assert_equal at(8, day: 11), NotificationWindow.next_open(at(21))
    assert_equal at(8, day: 11), NotificationWindow.next_open(at(23, 30))
  end

  test "next_open moves an early morning moment to 8am the same day" do
    assert_equal at(8), NotificationWindow.next_open(at(0, 15))
    assert_equal at(8), NotificationWindow.next_open(at(7, 59))
  end
end

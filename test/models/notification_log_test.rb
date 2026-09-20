require "test_helper"

class NotificationLogTest < ActiveSupport::TestCase
  test "can be created without an invitation" do
    log = NotificationLog.new(event: events(:one), notification_type: "reminder", sent_at: Time.current)

    assert log.valid?
  end
end

# Runs every 15 minutes (config/recurring.yml). Tells invitees about events
# whose response deadline passed without enough people saying yes. Like
# reminders, it stays quiet at night and catches up in the morning.
class NotifyCancellationsJob < ApplicationJob
  def perform
    return unless NotificationWindow.open?

    Event.awaiting_cancellation_notice.find_each(&:announce_cancellation)
  end
end

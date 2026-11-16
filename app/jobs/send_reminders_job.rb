# Runs every 15 minutes (config/recurring.yml) and stays quiet at night.
class SendRemindersJob < ApplicationJob
  def perform
    return unless NotificationWindow.open?

    Event.reminding.find_each(&:send_due_reminders)
  end
end

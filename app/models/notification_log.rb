class NotificationLog < ApplicationRecord
  belongs_to :event
  belongs_to :invitation, optional: true

  # Emails sent to invitees: the invitation itself and reminders to respond.
  scope :emails, -> { where(notification_type: %w[ invitation reminder ]) }
end

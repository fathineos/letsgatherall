class NotificationLog < ApplicationRecord
  belongs_to :event
  belongs_to :invitation, optional: true
end

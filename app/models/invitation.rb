class Invitation < ApplicationRecord
  belongs_to :event
  belongs_to :invitee, class_name: "User"
  belongs_to :inviter, class_name: "User"

  has_secure_token :token
  has_many :notification_logs, dependent: :destroy

  validates :invitee_id, uniqueness: { scope: :event_id, message: "is already invited" }

  enum :status, { yes: "yes", no: "no", tentative: "tentative" }
end

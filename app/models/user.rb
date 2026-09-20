class User < ApplicationRecord
  has_many :created_events, class_name: "Event", foreign_key: :creator_id, dependent: :nullify
  has_many :event_administrations, dependent: :destroy
  has_many :administered_events, through: :event_administrations, source: :event
  has_many :invitations, foreign_key: :invitee_id, dependent: :destroy
  has_many :sent_invitations, class_name: "Invitation", foreign_key: :inviter_id, dependent: :destroy

  validates :email, presence: true, uniqueness: true
end

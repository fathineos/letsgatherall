class Event < ApplicationRecord
  belongs_to :creator, class_name: "User", optional: true

  has_many :event_administrations, dependent: :destroy
  has_many :co_admins, through: :event_administrations, source: :user
  has_many :invitations, dependent: :destroy
  has_many :notification_logs, dependent: :destroy

  validates :name, :starts_at, presence: true
  validates :duration_minutes, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
end

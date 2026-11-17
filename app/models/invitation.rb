class Invitation < ApplicationRecord
  belongs_to :event
  belongs_to :invitee, class_name: "User"
  belongs_to :inviter, class_name: "User"

  has_secure_token :token
  has_many :notification_logs, dependent: :destroy

  validates :invitee_id, uniqueness: { scope: :event_id, message: "is already invited" }

  enum :status, { yes: "yes", no: "no", tentative: "tentative" }

  # How each answer is worded for invitees, in the order they are offered.
  ANSWER_LABELS = { "yes" => "Yes", "no" => "No", "tentative" => "Maybe" }.freeze

  # Emails the invitation, when invited and again on request. It is logged so
  # that the next automatic reminder waits a full interval from now.
  def send_invitation
    notification_logs.create!(event: event, notification_type: "invitation", sent_at: Time.current)
    EventMailer.invitation(self).deliver_later
  end

  # Records the invitee's answer; false when it isn't one of the statuses.
  def respond(answer, reasoning: nil)
    return false unless self.class.statuses.key?(answer)

    accepted_before = event.accepted_count
    saved = update(status: answer, reasoning: reasoning.presence, responded_at: Time.current)
    event.announce_minimum_change(accepted_before) if saved
    saved
  end
end

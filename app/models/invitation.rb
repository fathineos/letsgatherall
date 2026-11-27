class Invitation < ApplicationRecord
  belongs_to :event
  belongs_to :invitee, class_name: "User"
  belongs_to :inviter, class_name: "User"

  has_secure_token :token
  has_many :notification_logs, dependent: :destroy

  validates :invitee_id, uniqueness: { scope: :event_id, message: "is already invited" }

  # How the invitee is told about the event: by email or by text message.
  enum :channel, { email: "email", sms: "sms" }, prefix: :via

  validate :invitee_can_be_reached

  enum :status, { yes: "yes", no: "no", tentative: "tentative" }

  # How each answer is worded for invitees, in the order they are offered.
  ANSWER_LABELS = { "yes" => "Yes", "no" => "No", "tentative" => "Maybe" }.freeze

  # Emails the invitation, when invited and again on request. It is logged so
  # that the next automatic reminder waits a full interval from now.
  def send_invitation
    notification_logs.create!(event: event, notification_type: "invitation", sent_at: Time.current)
    notify :invitation
  end

  # Sends one of the event notifications (the EventMailer method names) over
  # the invitee's channel.
  def notify(kind, **options)
    if via_sms?
      SendSmsJob.perform_later(self, kind.to_s, **options)
    else
      EventMailer.public_send(kind, self, **options).deliver_later
    end
  end

  # Records the invitee's answer; false when it isn't one of the statuses.
  def respond(answer, reasoning: nil)
    return false unless self.class.statuses.key?(answer)

    accepted_before = event.accepted_count
    saved = update(status: answer, reasoning: reasoning.presence, responded_at: Time.current)
    event.announce_minimum_change(accepted_before) if saved
    saved
  end

  def recipient
    invitee
  end

  def sms_message
    SmsMessage.new(self)
  end

  private
    def invitee_can_be_reached
      if via_email? && invitee&.email.blank?
        errors.add(:invitee, "has no email address")
      elsif via_sms? && invitee&.phone.blank?
        errors.add(:invitee, "has no phone number")
      end
    end
end

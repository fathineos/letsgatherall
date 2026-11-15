class Event < ApplicationRecord
  belongs_to :creator, class_name: "User", optional: true

  has_many :event_administrations, dependent: :destroy
  has_many :co_admins, through: :event_administrations, source: :user
  has_many :invitations, dependent: :destroy
  has_many :notification_logs, dependent: :destroy

  validates :name, :starts_at, presence: true
  validates :duration_minutes, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true

  InviteResult = Struct.new(:added, :already_invited, :invalid) do
    def empty? = to_a.all?(&:empty?)
  end

  # Invites everyone in a free-form list of email addresses (separated by
  # commas, semicolons or whitespace). Unknown emails get a password-less User.
  def invite(emails, inviter:)
    result = InviteResult.new([], [], [])

    emails.to_s.downcase.split(/[\s,;]+/).reject(&:blank?).uniq.each do |email|
      next result.invalid << email unless URI::MailTo::EMAIL_REGEXP.match?(email)

      invitee = User.create_with(name: nil).find_or_create_by!(email: email)
      invitation = invitations.build(invitee: invitee, inviter: inviter)
      (invitation.save ? result.added : result.already_invited) << email
    end

    result
  end
end

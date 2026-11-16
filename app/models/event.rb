class Event < ApplicationRecord
  belongs_to :creator, class_name: "User", optional: true

  has_many :event_administrations, dependent: :destroy
  has_many :co_admins, through: :event_administrations, source: :user
  has_many :invitations, dependent: :destroy
  has_many :notification_logs, dependent: :destroy

  validates :name, :starts_at, presence: true
  validates :duration_minutes, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true

  # Reminder intervals are stored in hours and entered as a number plus a unit.
  INTERVAL_UNITS = { "hours" => 1, "days" => 24 }.freeze

  attr_writer :notification_interval_value, :notification_interval_unit

  before_validation :apply_notification_interval, if: -> { defined?(@notification_interval_value) }

  validates :notification_interval, if: :notifications_repeat?,
            numericality: { only_integer: true, greater_than: 0, message: "must be a whole number greater than 0" }

  def notification_interval_unit
    return @notification_interval_unit if INTERVAL_UNITS.key?(@notification_interval_unit)

    notification_interval.to_i.positive? && (notification_interval % 24).zero? ? "days" : "hours"
  end

  def notification_interval_value
    return @notification_interval_value if defined?(@notification_interval_value)

    notification_interval && notification_interval / INTERVAL_UNITS.fetch(notification_interval_unit)
  end

  # When a reminder was last sent to any of this event's invitees.
  def last_reminder_at
    notification_logs.where(notification_type: "reminder").maximum(:sent_at)
  end

  # Adds invitations_count (everyone invited) and yes_count, no_count and
  # tentative_count (their responses) to each event in a single query.
  scope :with_response_counts, -> {
    counts = Invitation.statuses.values.map do |status|
      "COUNT(CASE WHEN invitations.status = #{connection.quote(status)} THEN 1 END) AS #{status}_count"
    end

    left_joins(:invitations).group(:id)
      .select("events.*", "COUNT(invitations.id) AS invitations_count", *counts)
  }

  # Upcoming events that keep reminding invitees who haven't responded.
  scope :reminding, -> { where(notifications_repeat: true, starts_at: Time.current..) }

  # Emails every invitee who hasn't responded and hasn't heard from us (the
  # invitation or a reminder) for a full reminder interval.
  def send_due_reminders(now: Time.current)
    cutoff = now - notification_interval.hours
    reminders = notification_logs.where(notification_type: "reminder")
    last_reminded = reminders.group(:invitation_id).maximum(:sent_at)

    invitations.where(status: nil).each do |invitation|
      next if (last_reminded[invitation.id] || invitation.created_at) > cutoff

      reminders.create!(invitation: invitation, sent_at: now)
      EventMailer.reminder(invitation).deliver_later
    end
  end

  def ends_at
    starts_at + duration_minutes.to_i.minutes
  end

  def expired?
    ends_at.past?
  end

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
      next result.already_invited << email unless invitation.save

      EventMailer.invitation(invitation).deliver_later
      result.added << email
    end

    result
  end

  private
    def apply_notification_interval
      value = Integer(@notification_interval_value.to_s, exception: false)
      self.notification_interval = value && value * INTERVAL_UNITS.fetch(notification_interval_unit)
    end
end

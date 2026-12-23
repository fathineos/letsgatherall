class Event < ApplicationRecord
  belongs_to :creator, class_name: "User", optional: true

  has_many :event_administrations, dependent: :destroy
  has_many :co_admins, through: :event_administrations, source: :user
  has_many :invitations, dependent: :destroy
  has_many :notification_logs, dependent: :destroy

  validates :name, :starts_at, presence: true
  validates :duration_minutes, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validates :min_accepted, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validate :respond_by_is_in_the_future_and_before_the_event, if: :respond_by?

  # Reminder intervals are stored in hours and entered as a number plus a unit.
  INTERVAL_UNITS = { "hours" => 1, "days" => 24 }.freeze

  attr_writer :notification_interval_value, :notification_interval_unit

  # Changing the deadline or the minimum can un-cancel an event, so it may be
  # announced again if it is later cancelled afresh.
  before_save -> { self.cancellation_notified_at = nil }, if: -> { will_save_change_to_respond_by? || will_save_change_to_min_accepted? }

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

  # When an invitation or reminder was last sent to any of this event's invitees.
  def last_emailed_at
    notification_logs.emails.maximum(:sent_at)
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
  # Upcoming events past their response deadline that invitees haven't yet been
  # told about. Whether they are really cancelled is up to #cancelled?.
  scope :awaiting_cancellation_notice, -> {
    where(cancellation_notified_at: nil, starts_at: Time.current..)
      .where.not(min_accepted: nil).where(respond_by: ..Time.current)
  }

  # Reminders stop once the response deadline, if there is one, has passed.
  scope :reminding, -> {
    where(notifications_repeat: true, starts_at: Time.current..)
      .where(respond_by: [ nil, Time.current.. ])
  }

  # Emails every invitee who hasn't responded and hasn't heard from us (the
  # invitation, a manual resend or a reminder) for a full reminder interval.
  def send_due_reminders(now: Time.current)
    return if respond_by && respond_by <= now

    cutoff = now - notification_interval.hours
    last_emailed = notification_logs.emails.group(:invitation_id).maximum(:sent_at)

    invitations.where(status: nil).each do |invitation|
      next if (last_emailed[invitation.id] || invitation.created_at) > cutoff

      notification_logs.create!(invitation: invitation, notification_type: "reminder", sent_at: now)
      last_reminder?(now) ? invitation.notify(:reminder, last: true) : invitation.notify(:reminder)
    end
  end

  # Sends a free-text message from +sender+ to some of the invitees (all of them
  # by default), each by email or text message as they were invited.
  def announce(text, sender:, to: invitations)
    to.includes(:invitee).each { |invitation| invitation.notify(:announcement, text: text, sender: sender) }
  end

  def accepted_count
    invitations.yes.count
  end

  def min_accepted_reached?
    min_accepted.present? && accepted_count >= min_accepted
  end

  # Tells every invitee when the number of "yes" answers crosses the minimum:
  # once it is reached, and again if someone backs out and it is lost.
  def announce_minimum_change(accepted_before)
    return if min_accepted.blank? || expired?

    accepted_after = accepted_count
    if accepted_before < min_accepted && accepted_after >= min_accepted
      invitations.includes(:invitee).each { |invitation| invitation.notify(:minimum_reached) }
    elsif accepted_before >= min_accepted && accepted_after < min_accepted
      invitations.includes(:invitee).each { |invitation| invitation.notify(:minimum_lost) }
    end
  end

  # Emails every invitee, once, that the event is cancelled.
  def announce_cancellation
    return if cancellation_notified_at || expired? || !cancelled?

    update_column(:cancellation_notified_at, Time.current)
    invitations.includes(:invitee).each { |invitation| invitation.notify(:cancelled) }
  end

  # True when no further automatic reminder will follow one sent at +now+,
  # because the next one would fall at or after the response deadline (or, with
  # no deadline, the start of the event). Nothing is sent in the quiet hours, so
  # a reminder due overnight counts as going out at 8am.
  def last_reminder?(now = Time.current)
    NotificationWindow.next_open(now + notification_interval.hours) >= (respond_by || starts_at)
  end

  def ends_at
    starts_at + duration_minutes.to_i.minutes
  end

  def expired?
    ends_at.past?
  end

  def response_deadline_passed?
    respond_by.present? && respond_by.past?
  end

  # Cancelled when the response deadline passed without enough people saying
  # yes. Pass the yes count when it is already known to skip a query.
  def cancelled?(accepted = nil)
    response_deadline_passed? && min_accepted.present? && (accepted || accepted_count) < min_accepted
  end

  InviteResult = Struct.new(:added, :already_invited, :invalid) do
    def empty? = to_a.all?(&:empty?)
  end

  # Invites everyone in a free-form list of email addresses, 10-digit phone
  # numbers and the inviter's team names (separated by commas, semicolons or new
  # lines; addresses and numbers also by spaces). Emails are invited by email
  # and phone numbers by SMS. Unknown contacts get a password-less User.
  def invite(text, inviter:)
    result = InviteResult.new([], [], [])

    contacts_in(text, teams: inviter.teams).uniq.each do |contact|
      invitee = User.find_or_create_by_contact(contact)
      next result.invalid << contact unless invitee

      channel = invitee.email == contact ? :email : :sms
      contact = invitee.phone if channel == :sms

      invitation = invitations.build(invitee: invitee, inviter: inviter, channel: channel)
      next result.already_invited << contact unless invitation.save

      invitation.send_invitation
      result.added << contact
    end

    result
  end

  def created_by?(user)
    creator_id == user.id
  end

  AdministratorResult = Struct.new(:added, :already_administrators, :invalid) do
    def empty? = to_a.all?(&:empty?)
  end

  # Makes co-administrators of everyone in a free-form list of usernames, email
  # addresses and 10-digit phone numbers, and tells each of them: by SMS when
  # added by phone number, else by email. Unknown addresses and numbers get a
  # password-less User, who can administer the event after signing up.
  def add_administrators(contacts)
    result = AdministratorResult.new([], [], [])

    contacts.to_s.downcase.split(/[\s,;]+/).reject(&:blank?).uniq.each do |contact|
      user = User.find_or_create_by_contact(contact) || User.find_by(username: contact)
      next result.invalid << contact unless user
      next result.already_administrators << contact if created_by?(user)

      administration = event_administrations.build(user: user)
      next result.already_administrators << contact unless administration.save

      by_phone = user.phone.present? && User.normalize_value_for(:phone, contact) == user.phone
      administration.send_notification(by_phone || user.email.blank? ? :sms : :email)
      result.added << contact
    end

    result
  end

  private
    # A team name stands for its members; anything else is split into
    # addresses and numbers.
    def contacts_in(text, teams:)
      text.to_s.split(/[,;\n]+/).flat_map do |entry|
        team = teams.named(entry) if entry.present?
        team ? team.contacts : entry.downcase.split(/\s+/)
      end.compact_blank.map(&:downcase)
    end

    # Only checked when the deadline is set or changed, so an event can still be
    # edited after its deadline has passed.
    def respond_by_is_in_the_future_and_before_the_event
      if will_save_change_to_respond_by? && respond_by <= Time.current
        errors.add(:respond_by, "must be in the future")
      end
      errors.add(:respond_by, "must be before the event starts") if starts_at && respond_by >= starts_at
    end

    def apply_notification_interval
      value = Integer(@notification_interval_value.to_s, exception: false)
      self.notification_interval = value && value * INTERVAL_UNITS.fetch(notification_interval_unit)
    end
end

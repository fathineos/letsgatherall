# The text of each notification when an invitee is reached by SMS. It mirrors
# EventMailer: one method per email, each returning the message body. Texts are
# kept short: long names are cut, and the RSVP page has the rest of the details.
class SmsMessage
  def initialize(invitation)
    @invitation = invitation
    @event = invitation.event
  end

  def invitation
    where = ", #{@event.location.truncate(15)}" if @event.location.present?
    "#{inviter} invites you: #{name}, #{time}#{where}. RSVP: #{rsvp_url}"
  end

  def reminder(last: false)
    prefix = last ? "Last reminder" : "Reminder"
    "#{prefix}: #{name}, #{time}. RSVP: #{rsvp_url}"
  end

  def minimum_reached
    "#{name} is on, #{time}! #{tally} yes. #{rsvp_url}"
  end

  def minimum_lost
    "#{name}: only #{tally} yes now. RSVP: #{rsvp_url}"
  end

  # A free-text message from an organiser. The link is left out to save room.
  def announcement(text:, **)
    "#{name}: #{text}"
  end

  def cancelled
    "#{name}, #{time}, is cancelled: only #{tally} said yes."
  end

  private
    def inviter
      (@invitation.inviter.name.presence || @invitation.inviter.contact).truncate(14)
    end

    def name
      @event.name.truncate(25)
    end

    # Day/month and time; the year goes without saying.
    def time
      I18n.l(@event.starts_at, format: "%-d/%-m %H:%M")
    end

    def tally
      "#{@event.accepted_count}/#{@event.min_accepted}"
    end

    def rsvp_url
      Rails.application.routes.url_helpers.rsvp_url(@invitation.token, **ActionMailer::Base.default_url_options)
    end
end

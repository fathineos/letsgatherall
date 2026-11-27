# The text of each notification when an invitee is reached by SMS. It mirrors
# EventMailer: one method per email, each returning the message body. Messages
# are kept short and link to the RSVP page instead of listing each answer.
class SmsMessage
  def initialize(invitation)
    @invitation = invitation
    @event = invitation.event
  end

  def invitation
    "#{inviter} invited you to #{@event.name}. #{details} Can you make it? #{rsvp_url}"
  end

  def reminder(last: false)
    prefix = last ? "Last reminder" : "Reminder"
    "#{prefix}: can you make it to #{@event.name}? #{details} #{rsvp_url}"
  end

  def minimum_reached
    "#{@event.name} is happening! #{@event.accepted_count} of the #{@event.min_accepted} needed have accepted. #{details} #{rsvp_url}"
  end

  def minimum_lost
    "#{@event.name} no longer has enough people: only #{@event.accepted_count} of the #{@event.min_accepted} needed have accepted. Can you make it? #{rsvp_url}"
  end

  def cancelled
    "#{@event.name} is cancelled. The response deadline passed and only #{@event.accepted_count} of the #{@event.min_accepted} people needed said yes."
  end

  private
    def inviter
      @invitation.inviter.name.presence || @invitation.inviter.contact
    end

    def details
      [ ("Where: #{@event.location}." if @event.location.present?), "When: #{I18n.l(@event.starts_at, format: :long)}." ].compact.join(" ")
    end

    def rsvp_url
      Rails.application.routes.url_helpers.rsvp_url(@invitation.token, **ActionMailer::Base.default_url_options)
    end
end

# Both emails ask the same question and link to the RSVP page; only the
# subject differs.
class EventMailer < ApplicationMailer
  def invitation(invitation)
    rsvp invitation, subject: "You're invited to #{invitation.event.name}"
  end

  # +last+ warns the invitee that no more automatic reminders will follow.
  def reminder(invitation, last: false)
    @last_reminder = last
    subject = "can you make it to #{invitation.event.name}?"
    rsvp invitation, subject: last ? "Last reminder: #{subject}" : "Reminder: #{subject}"
  end

  # Sent to every invitee when enough people have said yes, and again if
  # someone backs out and the event drops below the minimum.
  def minimum_reached(invitation)
    minimum_change invitation, subject: "#{invitation.event.name} is happening!"
  end

  def minimum_lost(invitation)
    minimum_change invitation, subject: "#{invitation.event.name} no longer has enough people"
  end

  # Sent once to every invitee when the response deadline passes without enough
  # people having said yes.
  def cancelled(invitation)
    @invitation = invitation
    @event = invitation.event

    mail subject: "#{@event.name} is cancelled", to: invitation.invitee.email, reply_to: invitation.inviter.email
  end

  # A free-text message from one of the event's organisers.
  def announcement(invitation, text:, sender:)
    @invitation = invitation
    @event = invitation.event
    @text = text
    @sender_name = sender.name.presence || sender.contact

    mail subject: "A message about #{@event.name}", to: invitation.invitee.email, reply_to: sender.email
  end

  private
    def minimum_change(invitation, subject:)
      @invitation = invitation
      @event = invitation.event

      mail subject: subject, to: invitation.invitee.email, reply_to: invitation.inviter.email
    end

    def rsvp(invitation, subject:)
      @invitation = invitation
      @event = invitation.event

      mail subject: subject, to: invitation.invitee.email, reply_to: invitation.inviter.email, template_name: "rsvp"
    end
end

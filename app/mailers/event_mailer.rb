# Both emails ask the same question and link to the RSVP page; only the
# subject differs.
class EventMailer < ApplicationMailer
  def invitation(invitation)
    rsvp invitation, subject: "You're invited to #{invitation.event.name}"
  end

  def reminder(invitation)
    rsvp invitation, subject: "Reminder: can you make it to #{invitation.event.name}?"
  end

  private
    def rsvp(invitation, subject:)
      @invitation = invitation
      @event = invitation.event

      mail subject: subject, to: invitation.invitee.email, reply_to: invitation.inviter.email, template_name: "rsvp"
    end
end

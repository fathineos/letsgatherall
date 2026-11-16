class EventMailer < ApplicationMailer
  def invitation(invitation)
    prepare invitation
    mail subject: "You're invited to #{@event.name}"
  end

  def reminder(invitation)
    prepare invitation
    mail subject: "Reminder: can you make it to #{@event.name}?"
  end

  private
    # Replies go to the inviter, which is how invitees respond for now.
    def prepare(invitation)
      @invitation = invitation
      @event = invitation.event
      @inviter = invitation.inviter
      @inviter_name = @inviter.name.presence || @inviter.email

      headers to: invitation.invitee.email, reply_to: @inviter.email
    end
end

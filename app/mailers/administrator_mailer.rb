class AdministratorMailer < ApplicationMailer
  # Tells someone they now administer an event, asking them to sign up first if
  # they have no account.
  def added(administration)
    @event = administration.event
    @user = administration.user
    @inviter = @event.creator&.name.presence || @event.creator&.contact || "Someone"

    mail subject: "You're an administrator of #{@event.name}", to: @user.email, reply_to: @event.creator&.email
  end
end

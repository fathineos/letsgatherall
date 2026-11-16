class InvitationsController < ApplicationController
  def create
    event = Current.user.created_events.find(params[:event_id])
    result = event.invite(params[:emails], inviter: Current.user)

    redirect_to event, **flash_for(result)
  end

  # Emails the invitation again to an invitee who hasn't responded.
  def resend
    event = Current.user.created_events.find(params[:event_id])
    invitation = event.invitations.find(params[:id])

    if invitation.status
      redirect_to event, alert: "#{invitation.invitee.email} has already responded."
    else
      invitation.send_invitation
      redirect_to event, notice: "Invitation sent to #{invitation.invitee.email}."
    end
  end

  private
    def flash_for(result)
      problems = []
      problems << "Already invited: #{result.already_invited.to_sentence}." if result.already_invited.any?
      problems << "Not valid email addresses: #{result.invalid.to_sentence}." if result.invalid.any?
      problems << "Enter at least one email address." if result.empty?

      flash = {}
      flash[:notice] = "Added #{helpers.pluralize(result.added.size, "invitee")}." if result.added.any?
      flash[:alert] = problems.join(" ") if problems.any?
      flash
    end
end

class InvitationsController < ApplicationController
  def create
    event = Current.user.managed_events.find(params[:event_id])
    result = event.invite(Array(params[:emails]).join("\n"), inviter: Current.user)

    redirect_to invitees_tab(event), **flash_for(result)
  end

  # Takes someone off the invitee list. A removed yes can bring the event below
  # its minimum, which the remaining invitees are told about.
  def destroy
    event = Current.user.managed_events.find(params[:event_id])
    invitation = event.invitations.find(params[:id])

    accepted_before = event.accepted_count
    invitation.destroy!
    event.announce_minimum_change(accepted_before)

    redirect_to invitees_tab(event), notice: "Removed #{invitation.invitee.contact}.", status: :see_other
  end

  # Emails the invitation again to an invitee who hasn't responded.
  def resend
    event = Current.user.managed_events.find(params[:event_id])
    invitation = event.invitations.find(params[:id])

    if invitation.status
      redirect_to invitees_tab(event), alert: "#{invitation.invitee.contact} has already responded."
    else
      invitation.send_invitation
      redirect_to invitees_tab(event), notice: "Invitation sent to #{invitation.invitee.contact}."
    end
  end

  private
    def invitees_tab(event)
      edit_event_path(event, tab: "invitees")
    end

    def flash_for(result)
      problems = []
      problems << "Already invited: #{result.already_invited.to_sentence}." if result.already_invited.any?
      problems << "Not valid email addresses or 10-digit phone numbers: #{result.invalid.to_sentence}." if result.invalid.any?
      problems << "Enter at least one email address or phone number." if result.empty?

      flash = {}
      flash[:notice] = "Added #{helpers.pluralize(result.added.size, "invitee")}." if result.added.any?
      flash[:alert] = problems.join(" ") if problems.any?
      flash
    end
end

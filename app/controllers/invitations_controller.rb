class InvitationsController < ApplicationController
  def create
    event = Current.user.created_events.find(params[:event_id])
    result = event.invite(params[:emails], inviter: Current.user)

    redirect_to event, **flash_for(result)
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

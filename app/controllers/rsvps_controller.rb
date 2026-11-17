# Where invitees answer an invitation. There is no sign-in: the token in the
# emailed link identifies the invitation.
class RsvpsController < ApplicationController
  allow_unauthenticated_access
  before_action :set_invitation

  # Links in the emails carry an answer, which is saved as soon as the link is
  # opened. The page then lets the invitee change it or add a note.
  def show
    save_response params[:answer], reasoning: @invitation.reasoning if params[:answer].present?
  end

  def update
    save_response params[:status], reasoning: params[:reasoning]
  end

  private
    def set_invitation
      @invitation = Invitation.find_by!(token: params[:token])
      @event = @invitation.event
    end

    def save_response(answer, reasoning:)
      if @event.expired?
        redirect_to rsvp_path(@invitation.token), alert: "This event has already ended."
      elsif @event.response_deadline_passed?
        redirect_to rsvp_path(@invitation.token), alert: "The deadline to respond has passed."
      elsif @invitation.respond(answer, reasoning: reasoning)
        redirect_to rsvp_path(@invitation.token), notice: "Thanks, your response is saved. You can change it below."
      else
        redirect_to rsvp_path(@invitation.token), alert: "Choose Yes, No or Maybe."
      end
    end
end

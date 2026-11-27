# The co-administrators of an event, which only its creator can change.
class AdministratorsController < ApplicationController
  before_action :set_event

  def create
    result = @event.add_administrators(Array(params[:contacts]).join(" "))

    redirect_to administrators_tab, **flash_for(result)
  end

  def destroy
    administration = @event.event_administrations.find(params[:id])
    administration.destroy!

    redirect_to administrators_tab, notice: "Removed #{administration.user.contact}.", status: :see_other
  end

  private
    def set_event
      @event = Current.user.created_events.find(params[:event_id])
    end

    def administrators_tab
      edit_event_path(@event, tab: "administrators")
    end

    def flash_for(result)
      problems = []
      problems << "Already an administrator: #{result.already_administrators.to_sentence}." if result.already_administrators.any?
      problems << "Not valid usernames, email addresses or 10-digit phone numbers: #{result.invalid.to_sentence}." if result.invalid.any?
      problems << "Enter a username, email address or phone number." if result.empty?

      flash = {}
      flash[:notice] = "Added #{helpers.pluralize(result.added.size, "administrator")}." if result.added.any?
      flash[:alert] = problems.join(" ") if problems.any?
      flash
    end
end

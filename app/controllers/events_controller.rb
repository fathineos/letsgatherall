class EventsController < ApplicationController
  def new
    @event = Event.new
  end

  def create
    @event = Current.user.created_events.new(event_params)

    if @event.save
      redirect_to @event, notice: "Event created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @event = Current.user.created_events.find(params[:id])
    @invitations = @event.invitations.includes(:invitee).order(:created_at, :id)
  end

  private
    def event_params
      params.expect(event: %i[ name description location starts_at duration_minutes ])
    end
end

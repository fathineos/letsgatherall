class EventsController < ApplicationController
  def new
    @event = Event.new
  end

  def create
    @event = Current.user.created_events.new(event_params)

    if @event.save
      redirect_to edit_event_path(@event, tab: "invitees"), notice: "Event created. Now add your invitees."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @event = Current.user.created_events.find(params[:id])
    load_invitations
  end

  def edit
    @event = Current.user.created_events.find(params[:id])
    load_invitations
  end

  def update
    @event = Current.user.created_events.find(params[:id])

    if @event.update(event_params)
      redirect_to @event, notice: "Event updated."
    else
      load_invitations
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    event = Current.user.created_events.find(params[:id])
    event.destroy!

    redirect_to root_path, notice: "Deleted #{event.name}.", status: :see_other
  end

  private
    def load_invitations
      @invitations = @event.invitations.includes(:invitee).order(:created_at, :id)
    end

    def event_params
      params.expect(event: %i[ name description location starts_at duration_minutes min_accepted respond_by
                               notifications_repeat notification_interval_value notification_interval_unit ])
    end
end

# Suggests existing users to add as co-administrators, matched on username,
# name, email or phone, including people who haven't signed up. Nobody who
# already administers the event is offered.
class AdministratorSearchesController < ApplicationController
  MIN_QUERY_LENGTH = 2
  LIMIT = 8

  def index
    event = Current.user.created_events.find(params[:event_id])
    query = params[:q].to_s.strip

    users = if query.length < MIN_QUERY_LENGTH
      []
    else
      User.matching(query)
          .where.not(id: event.event_administrations.select(:user_id)).where.not(id: event.creator_id)
          .order(:name, :username).limit(LIMIT)
    end

    render json: users.map { |user| user.slice(:name, :username, :email, :phone) }
  end
end

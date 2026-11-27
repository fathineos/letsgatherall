# Suggests existing users to invite, matched on username, name or email,
# including people who were only ever invited and haven't signed up. Neither
# you nor anyone already invited to the event is offered.
class InviteeSearchesController < ApplicationController
  MIN_QUERY_LENGTH = 2
  LIMIT = 8

  def index
    event = Current.user.managed_events.find(params[:event_id])
    query = params[:q].to_s.strip

    users = if query.length < MIN_QUERY_LENGTH
      []
    else
      User.matching(query)
          .where.not(id: event.invitations.select(:invitee_id)).where.not(id: Current.user.id)
          .order(:name, :username).limit(LIMIT)
    end

    render json: users.map { |user| user.slice(:name, :username, :email, :phone) }
  end
end

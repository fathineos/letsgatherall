# Suggests your teams and existing users to invite, matched on username, name,
# email or phone, including people who were only ever invited and haven't
# signed up. Neither you nor anyone already invited to the event is offered.
class InviteeSearchesController < ApplicationController
  MIN_QUERY_LENGTH = 2
  LIMIT = 8

  def index
    event = Current.user.managed_events.find(params[:event_id])
    query = params[:q].to_s.strip

    return render(json: []) if query.length < MIN_QUERY_LENGTH

    teams = Current.user.teams.where("LOWER(name) LIKE ? ESCAPE '\\'", "%#{Team.sanitize_sql_like(query.downcase)}%")
                        .order(:name).limit(LIMIT).includes(:team_memberships)
    users = User.matching(query)
                .where.not(id: event.invitations.select(:invitee_id)).where.not(id: Current.user.id)
                .order(:name, :username).limit(LIMIT)

    render json: teams.map { |team| { team: team.name, size: team.team_memberships.size } } +
                 users.map { |user| user.slice(:name, :username, :email, :phone) }
  end
end

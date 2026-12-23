# Saves some of an event's invitees as a team, to invite them together later.
class TeamsController < ApplicationController
  def create
    event = Current.user.managed_events.find(params[:event_id])
    team = Current.user.teams.build(name: params[:name])
    event.invitations.where(id: Array(params[:invitation_ids])).includes(:invitee).each do |invitation|
      team.team_memberships.build(user: invitation.invitee, channel: invitation.channel)
    end

    if team.save
      redirect_to invitees_tab(event),
                  notice: "Created team #{team.name} with #{helpers.pluralize(team.team_memberships.size, "person")}. Type its name in Add an invitee to invite them all."
    else
      redirect_to invitees_tab(event), alert: "Couldn't create the team: #{team.errors.full_messages.to_sentence.downcase}."
    end
  end

  private
    def invitees_tab(event)
      edit_event_path(event, tab: "invitees")
    end
end

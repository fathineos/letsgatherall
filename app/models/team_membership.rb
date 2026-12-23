# Someone in a team, with how they are invited: by email or text message,
# copied from their invitation when the team was made.
class TeamMembership < ApplicationRecord
  belongs_to :team
  belongs_to :user

  enum :channel, { email: "email", sms: "sms" }, prefix: :via

  validates :user_id, uniqueness: { scope: :team_id }

  def contact
    via_sms? ? user.phone : user.email
  end
end

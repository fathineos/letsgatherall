# A named group of people a user invites together, by typing the team's name
# in the Add an invitee field. Each user has their own teams.
class Team < ApplicationRecord
  belongs_to :owner, class_name: "User"
  has_many :team_memberships, dependent: :destroy
  has_many :users, through: :team_memberships

  normalizes :name, with: ->(name) { name.squish }

  # Commas, semicolons and new lines separate entries in the Add an invitee
  # field, so a name can't contain them.
  validates :name, presence: true, length: { maximum: 40 },
                   format: { with: /\A[^,;\n]*\z/, message: "can't contain commas or semicolons" },
                   uniqueness: { scope: :owner_id, case_sensitive: false }
  validates :team_memberships, presence: { message: "need at least one person" }

  # The owner's team with this name, ignoring case and extra spaces.
  def self.named(name)
    find_by("LOWER(name) = ?", normalize_value_for(:name, name.to_s).downcase)
  end

  # How each member is invited: their email, or their phone number if they
  # are reached by text message.
  def contacts
    team_memberships.includes(:user).filter_map { |membership| membership.contact }
  end
end

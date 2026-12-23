class CreateTeams < ActiveRecord::Migration[8.1]
  def change
    create_table :teams do |t|
      t.references :owner, null: false, foreign_key: { to_table: :users }
      t.string :name, null: false
      t.timestamps
    end
    add_index :teams, "owner_id, LOWER(name)", unique: true, name: "index_teams_on_owner_id_and_lower_name"

    create_table :team_memberships do |t|
      t.references :team, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :channel, null: false, default: "email"
      t.timestamps
    end
    add_index :team_memberships, %i[ team_id user_id ], unique: true
  end
end

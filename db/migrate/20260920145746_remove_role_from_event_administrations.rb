class RemoveRoleFromEventAdministrations < ActiveRecord::Migration[8.1]
  def change
    remove_column :event_administrations, :role, :string
  end
end

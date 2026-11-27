class AddUniqueIndexToEventAdministrations < ActiveRecord::Migration[8.1]
  def change
    add_index :event_administrations, %i[ event_id user_id ], unique: true
  end
end

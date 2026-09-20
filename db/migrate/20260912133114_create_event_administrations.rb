class CreateEventAdministrations < ActiveRecord::Migration[8.1]
  def change
    create_table :event_administrations do |t|
      t.references :event, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :role

      t.timestamps
    end
  end
end

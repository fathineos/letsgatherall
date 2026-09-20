class CreateEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :events do |t|
      t.string :name
      t.text :description
      t.string :location
      t.references :creator, null: false, foreign_key: { to_table: :users }
      t.boolean :notifications_repeat
      t.integer :notification_interval

      t.timestamps
    end
  end
end

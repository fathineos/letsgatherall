class AllowNullCreatorOnEvents < ActiveRecord::Migration[8.1]
  def up
    remove_foreign_key :events, column: :creator_id
    change_column_null :events, :creator_id, true
    add_foreign_key :events, :users, column: :creator_id, on_delete: :nullify
  end

  def down
    remove_foreign_key :events, column: :creator_id
    change_column_null :events, :creator_id, false
    add_foreign_key :events, :users, column: :creator_id
  end
end

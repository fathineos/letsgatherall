class AddScheduleToEvents < ActiveRecord::Migration[8.1]
  def change
    add_column :events, :starts_at, :datetime
    add_column :events, :duration_minutes, :integer
  end
end

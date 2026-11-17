class AddCancellationNotifiedAtToEvents < ActiveRecord::Migration[8.1]
  def change
    add_column :events, :cancellation_notified_at, :datetime
  end
end

class AddMinAcceptedToEvents < ActiveRecord::Migration[8.1]
  def change
    add_column :events, :min_accepted, :integer
  end
end

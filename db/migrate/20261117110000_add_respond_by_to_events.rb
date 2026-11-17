class AddRespondByToEvents < ActiveRecord::Migration[8.1]
  def change
    add_column :events, :respond_by, :datetime
  end
end

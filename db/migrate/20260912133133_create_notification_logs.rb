class CreateNotificationLogs < ActiveRecord::Migration[8.1]
  def change
    create_table :notification_logs do |t|
      t.references :event, null: false, foreign_key: true
      t.references :invitation, null: true, foreign_key: true
      t.string :notification_type
      t.datetime :sent_at

      t.timestamps
    end
  end
end

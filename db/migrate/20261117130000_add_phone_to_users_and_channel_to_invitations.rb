class AddPhoneToUsersAndChannelToInvitations < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :phone, :string
    add_index :users, :phone, unique: true

    # How the invitee is reached: "email" or "sms".
    add_column :invitations, :channel, :string, null: false, default: "email"
  end
end

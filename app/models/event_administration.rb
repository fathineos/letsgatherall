# Makes a user a co-administrator of an event. The creator is tracked on the
# event itself and administers it without one of these.
class EventAdministration < ApplicationRecord
  belongs_to :event
  belongs_to :user

  validates :user_id, uniqueness: { scope: :event_id, message: "is already an administrator" }
  validate :user_is_not_the_creator

  # Tells the user they were made an administrator, over :email or :sms. Those
  # without an account are asked to sign up.
  def send_notification(channel)
    if channel == :sms
      SendSmsJob.perform_later(self, "added")
    else
      AdministratorMailer.added(self).deliver_later
    end
  end

  def recipient
    user
  end

  def sms_message
    AdministratorSmsMessage.new(self)
  end

  private
    def user_is_not_the_creator
      errors.add(:user, "created the event") if user && event && user.id == event.creator_id
    end
end

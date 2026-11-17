# Preview all emails at http://localhost:3000/rails/mailers/event_mailer
class EventMailerPreview < ActionMailer::Preview
  def invitation
    EventMailer.invitation(Invitation.take)
  end

  def reminder
    EventMailer.reminder(Invitation.take)
  end

  def minimum_reached
    EventMailer.minimum_reached(Invitation.take)
  end

  def cancelled
    EventMailer.cancelled(Invitation.take)
  end

  def minimum_lost
    EventMailer.minimum_lost(Invitation.take)
  end
end

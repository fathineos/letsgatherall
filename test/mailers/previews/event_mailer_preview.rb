# Preview all emails at http://localhost:3000/rails/mailers/event_mailer
class EventMailerPreview < ActionMailer::Preview
  def invitation
    EventMailer.invitation(Invitation.take)
  end

  def reminder
    EventMailer.reminder(Invitation.take)
  end
end

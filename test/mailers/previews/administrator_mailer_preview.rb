# Preview all emails at http://localhost:3000/rails/mailers/administrator_mailer
class AdministratorMailerPreview < ActionMailer::Preview
  def added
    AdministratorMailer.added(EventAdministration.last || EventAdministration.new(event: Event.first, user: User.last))
  end
end

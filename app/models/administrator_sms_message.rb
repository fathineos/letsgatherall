# The text telling someone by SMS that they now administer an event. It mirrors
# AdministratorMailer.
class AdministratorSmsMessage
  def initialize(administration)
    @user = administration.user
    @event = administration.event
  end

  def added
    intro = "You're now admin of #{@event.name.truncate(25)}."

    if @user.password_set?
      "#{intro} #{url(:event_url, @event)}"
    else
      "#{intro} To get access, sign up with #{@user.phone}: #{url(:new_user_url)}"
    end
  end

  private
    def url(name, *arguments)
      Rails.application.routes.url_helpers.public_send(name, *arguments, **ActionMailer::Base.default_url_options)
    end
end

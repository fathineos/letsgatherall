class ApplicationMailer < ActionMailer::Base
  # Gmail only sends as the account it authenticates with.
  default from: -> { email_address_with_name(Rails.application.credentials.dig(:smtp, :user_name) || "from@example.com", "Let's Gather All") }
  layout "mailer"
end

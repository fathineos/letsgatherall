# Sends one SMS notification to an invitee. The text is built when the job
# runs, like an email, so it reflects the event as it is then.
class SendSmsJob < ApplicationJob
  retry_on Sms::DeliveryError, wait: :polynomially_longer, attempts: 5

  def perform(invitation, kind, **options)
    Sms.deliver(to: invitation.invitee.phone, body: SmsMessage.new(invitation).public_send(kind, **options))
  end
end

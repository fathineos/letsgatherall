# Sends one SMS notification about an invitation or an event administration.
# The text is built when the job runs, like an email, so it reflects the event
# as it is then.
class SendSmsJob < ApplicationJob
  retry_on Sms::DeliveryError, wait: :polynomially_longer, attempts: 5

  def perform(record, kind, **options)
    Sms.deliver(to: record.recipient.phone, body: record.sms_message.public_send(kind, **options))
  end
end

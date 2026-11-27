# The default adapter: nothing is sent, the message is only logged.
class Sms::LogAdapter
  def deliver(to:, body:)
    Rails.logger.info "[SMS to #{to}] #{body}"
  end
end

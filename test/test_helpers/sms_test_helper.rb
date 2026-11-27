# Collects the text messages sent during a test instead of logging them.
class Sms::TestAdapter
  attr_reader :deliveries

  def initialize
    @deliveries = []
  end

  def deliver(to:, body:)
    @deliveries << { to: to, body: body }
  end
end

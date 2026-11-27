# Sends text messages through a pluggable adapter. An adapter is any object
# that responds to #deliver(to:, body:) and raises Sms::DeliveryError when a
# message can safely be sent again. config/initializers/sms.rb picks the real
# one; until it is configured, messages are only written to the log.
module Sms
  class DeliveryError < StandardError; end

  class << self
    attr_writer :adapter

    def adapter
      @adapter ||= LogAdapter.new
    end

    def deliver(to:, body:)
      adapter.deliver(to: to, body: body)
    end
  end
end

require "net/http"

# Sends text messages through an IFTTT Webhooks applet: each message is POSTed
# as JSON to the applet's "send_sms" event, and the applet does the sending.
class Sms::IftttAdapter
  EVENT = "send_sms"

  # Failures that happen before IFTTT can have received the request.
  CONNECTION_ERRORS = [ Net::OpenTimeout, SocketError, Errno::ECONNREFUSED, Errno::EHOSTUNREACH, Errno::ENETUNREACH ].freeze

  def initialize(key:, http: Net::HTTP)
    @uri = URI("https://maker.ifttt.com/trigger/#{EVENT}/json/with/key/#{key}")
    @http = http
  end

  # Raises Sms::DeliveryError when the message certainly wasn't accepted, so it
  # is safe to try again. Other errors, such as a timeout while waiting for the
  # answer, pass through: retrying those could send the message twice.
  def deliver(to:, body:)
    # The applet's filter code reads the event name from the body, not the URL.
    response = post({ event: EVENT, recipient_phone: to, text: body }.to_json)
    return if response.is_a?(Net::HTTPSuccess)

    # The URL holds the secret key, so it stays out of the message.
    raise Sms::DeliveryError, "IFTTT answered #{response.code} #{response.message}"
  rescue *CONNECTION_ERRORS => error
    raise Sms::DeliveryError, "Could not connect to IFTTT: #{error.class}"
  end

  private
    def post(json)
      @http.start(@uri.host, @uri.port, use_ssl: true, open_timeout: 5, read_timeout: 10) do |connection|
        connection.post(@uri.path, json, "Content-Type" => "application/json")
      end
    end
end

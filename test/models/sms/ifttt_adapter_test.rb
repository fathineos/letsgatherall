require "test_helper"

class Sms::IftttAdapterTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  # Stands in for Net::HTTP, recording the request instead of sending it.
  class FakeHttp
    attr_reader :host, :options, :path, :body, :headers

    def initialize(response = Net::HTTPOK.new("1.1", "200", "OK"), error: nil)
      @response, @error = response, error
    end

    def start(host, _port, **options)
      raise @error if @error
      @host, @options = host, options
      yield self
    end

    def post(path, body, headers)
      @path, @body, @headers = path, body, headers
      @response
    end
  end

  test "posts the event, recipient and text as JSON to the send_sms event" do
    http = FakeHttp.new

    Sms::IftttAdapter.new(key: "test-key", http: http).deliver(to: "5551234567", body: "Hello")

    assert_equal "maker.ifttt.com", http.host
    assert http.options[:use_ssl]
    assert_equal "/trigger/send_sms/json/with/key/test-key", http.path
    assert_equal({ "event" => "send_sms", "recipient_phone" => "5551234567", "text" => "Hello" }, JSON.parse(http.body))
    assert_equal "application/json", http.headers["Content-Type"]
  end

  test "a rejected request raises a delivery error without the key" do
    http = FakeHttp.new(Net::HTTPUnauthorized.new("1.1", "401", "Unauthorized"))

    error = assert_raises(Sms::DeliveryError) { Sms::IftttAdapter.new(key: "test-key", http: http).deliver(to: "5551234567", body: "Hello") }

    assert_equal "IFTTT answered 401 Unauthorized", error.message
  end

  test "failing to connect raises a delivery error but a slow answer is not retried" do
    unreachable = Sms::IftttAdapter.new(key: "test-key", http: FakeHttp.new(error: Net::OpenTimeout))
    slow = Sms::IftttAdapter.new(key: "test-key", http: FakeHttp.new(error: Net::ReadTimeout))

    assert_raises(Sms::DeliveryError) { unreachable.deliver(to: "5551234567", body: "Hello") }
    assert_raises(Net::ReadTimeout) { slow.deliver(to: "5551234567", body: "Hello") }
  end

  test "the job tries again after a delivery error" do
    Sms.adapter = Sms::IftttAdapter.new(key: "test-key", http: FakeHttp.new(error: SocketError))
    invitation = invitations(:one)
    invitation.invitee.update!(phone: "5551234567")

    assert_enqueued_with(job: SendSmsJob) { SendSmsJob.perform_now(invitation, "invitation") }
  end
end

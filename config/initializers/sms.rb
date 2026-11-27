# Text messages go out through IFTTT once ifttt.webhook_key is set with
# bin/rails credentials:edit. Without it they are only written to the log.
Rails.application.config.to_prepare do
  if (key = Rails.application.credentials.dig(:ifttt, :webhook_key))
    Sms.adapter = Sms::IftttAdapter.new(key: key)
  end
end

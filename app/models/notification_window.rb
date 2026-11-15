# Invitees are only notified during the day: from 8am up to (not including)
# 9pm, in the application's time zone. Anything due in the quiet hours waits
# until 8am.
module NotificationWindow
  OPENS_AT = 8
  CLOSES_AT = 21

  def self.open?(time = Time.current)
    time.in_time_zone.hour.between?(OPENS_AT, CLOSES_AT - 1)
  end

  # The earliest moment at or after +time+ when a notification may be sent.
  def self.next_open(time = Time.current)
    time = time.in_time_zone
    return time if open?(time)

    day = time.hour >= CLOSES_AT ? time.to_date + 1 : time.to_date
    Time.zone.local(day.year, day.month, day.day, OPENS_AT)
  end
end

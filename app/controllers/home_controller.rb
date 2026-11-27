class HomeController < ApplicationController
  def index
    @events = Current.user.managed_events.with_response_counts.sort_by(&:starts_at)
    @events = @events.reject(&:expired?) + @events.select(&:expired?).reverse
  end
end

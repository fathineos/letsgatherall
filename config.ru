# This file is used by Rack-based servers to start the application.

require_relative "config/environment"

# Mounted under RAILS_RELATIVE_URL_ROOT (e.g. /events) when it is set, so the
# app can share a host with other services behind a proxy.
map(Rails.application.config.relative_url_root.presence || "/") { run Rails.application }
Rails.application.load_server

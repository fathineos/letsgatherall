module ApplicationHelper
  EVENT_TABS = %w[ details invitees administrators ].freeze

  # The tab an event page opens on, as asked for in the URL.
  def event_tab
    params[:tab].presence_in(EVENT_TABS) || EVENT_TABS.first
  end

  # The classes of a tab's pane, showing it when it is the one open.
  def event_pane_class(tab)
    [ "tab-pane fade", ("show active" if event_tab == tab) ]
  end
end

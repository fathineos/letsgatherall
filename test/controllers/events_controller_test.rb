require "test_helper"

class EventsControllerTest < ActionDispatch::IntegrationTest
  def valid_params
    { event: { name: "Picnic", description: "Bring snacks", location: "Park",
               starts_at: "2027-05-01T12:30", duration_minutes: 90 } }
  end

  test "new requires authentication" do
    get new_event_path
    assert_redirected_to new_session_path
  end

  test "new renders the form" do
    sign_in_as users(:one)
    get new_event_path

    assert_response :success
    %w[name description location starts_at duration_minutes].each do |field|
      assert_select "[name='event[#{field}]']"
    end
    assert_select "[name='event[notification_interval]']", false
  end

  test "create requires authentication" do
    assert_no_difference "Event.count" do
      post events_path, params: valid_params
    end
    assert_redirected_to new_session_path
  end

  test "create saves the event for the current user" do
    sign_in_as users(:one)

    assert_difference "Event.count", 1 do
      post events_path, params: valid_params
    end

    event = Event.order(:id).last
    assert_redirected_to edit_event_path(event, tab: "invitees")
    assert_equal users(:one), event.creator
    assert_equal "Picnic", event.name
    assert_equal Time.zone.local(2027, 5, 1, 12, 30), event.starts_at
    assert_equal 90, event.duration_minutes
  end

  test "create ignores a creator_id param" do
    sign_in_as users(:one)
    post events_path, params: { event: valid_params[:event].merge(creator_id: users(:two).id) }

    assert_equal users(:one), Event.order(:id).last.creator
  end

  test "create with invalid data re-renders the form" do
    sign_in_as users(:one)

    assert_no_difference "Event.count" do
      post events_path, params: { event: valid_params[:event].merge(name: "", starts_at: "") }
    end

    assert_response :unprocessable_entity
    assert_select ".invalid-feedback", 2
  end

  test "show renders the creator's event" do
    sign_in_as users(:one)
    get event_path(events(:one))

    assert_response :success
    assert_select "h1", events(:one).name
  end

  test "show hides other users' events" do
    sign_in_as users(:one)
    get event_path(events(:two))

    assert_response :not_found
  end

  test "destroy deletes the creator's event with its invitations" do
    sign_in_as users(:one)

    assert_difference -> { Event.count } => -1, -> { Invitation.count } => -1 do
      delete event_path(events(:one))
    end

    assert_redirected_to root_path
    assert_equal "Deleted Birthday Party.", flash[:notice]
  end

  test "destroy is limited to the creator's events" do
    sign_in_as users(:one)

    assert_no_difference "Event.count" do
      delete event_path(events(:two))
    end
    assert_response :not_found
  end

  test "destroy requires authentication" do
    assert_no_difference "Event.count" do
      delete event_path(events(:one))
    end
    assert_redirected_to new_session_path
  end

  test "show links to the edit page" do
    sign_in_as users(:one)
    get event_path(events(:one))

    assert_select "a[href='#{edit_event_path(events(:one))}']", /Edit/
  end

  test "edit renders the form with the event's values" do
    sign_in_as users(:one)
    get edit_event_path(events(:one))

    assert_response :success
    assert_select "input[name='event[name]'][value='Birthday Party']"
    assert_select "input[type=submit][value='Save changes']"
  end

  test "update saves changes" do
    sign_in_as users(:one)
    patch event_path(events(:one)), params: { event: { name: "Renamed", starts_at: "2027-01-02T10:00" } }

    assert_redirected_to event_path(events(:one))
    assert_equal "Renamed", events(:one).reload.name
    assert_equal Time.zone.local(2027, 1, 2, 10), events(:one).starts_at
  end

  test "update with invalid data re-renders the form" do
    sign_in_as users(:one)
    patch event_path(events(:one)), params: { event: { name: "" } }

    assert_response :unprocessable_entity
    assert_select ".invalid-feedback"
    assert_equal "Birthday Party", events(:one).reload.name
  end

  test "edit and update are limited to the creator's events" do
    sign_in_as users(:one)

    get edit_event_path(events(:two))
    assert_response :not_found

    patch event_path(events(:two)), params: { event: { name: "Hacked" } }
    assert_response :not_found
    assert_equal "Team Offsite", events(:two).reload.name
  end

  test "forms offer the reminder options" do
    sign_in_as users(:one)

    get new_event_path
    assert_select "input[type=checkbox][name='event[notifications_repeat]']:not([checked])"
    assert_select "input[name='event[notification_interval_value]'][value='1']"
    assert_select "select[name='event[notification_interval_unit]'] option[selected]", "days"

    get edit_event_path(events(:two))
    assert_response :not_found

    events(:one).update!(notifications_repeat: true, notification_interval: 36)
    get edit_event_path(events(:one))
    assert_select "input[type=checkbox][name='event[notifications_repeat]'][checked]"
    assert_select "input[name='event[notification_interval_value]'][value='36']"
    assert_select "select[name='event[notification_interval_unit]'] option[selected]", "hours"
  end

  test "update saves the reminder options and the event page shows them" do
    sign_in_as users(:one)

    get event_path(events(:one))
    assert_select "#reminders", /Not repeated/

    patch event_path(events(:one)), params: { event: {
      notifications_repeat: "1", notification_interval_value: "2", notification_interval_unit: "days" } }

    assert_redirected_to event_path(events(:one))
    assert_equal 48, events(:one).reload.notification_interval
    follow_redirect!
    assert_select "#reminders", /Every 2 days\s+to invitees who haven't responded/
  end

  test "update rejects repeating reminders without a valid interval" do
    sign_in_as users(:one)
    patch event_path(events(:one)), params: { event: {
      notifications_repeat: "1", notification_interval_value: "0", notification_interval_unit: "hours" } }

    assert_response :unprocessable_entity
    assert_select ".invalid-feedback", "must be a whole number greater than 0"
    assert_not events(:one).reload.notifications_repeat?
  end

  test "show displays when the last invitation or reminder was sent" do
    sign_in_as users(:one)
    sent_at = Time.zone.local(2026, 9, 20, 10, 15)
    events(:one).notification_logs.create!(notification_type: "reminder", sent_at: sent_at)
    events(:one).notification_logs.create!(notification_type: "response", sent_at: sent_at + 2.days)

    get event_path(events(:one))
    assert_select "#last-emailed", /Last invitation or reminder sent\s+September 20, 2026 10:15/

    events(:one).notification_logs.create!(notification_type: "invitation", sent_at: sent_at + 1.day)
    get event_path(events(:one))
    assert_select "#last-emailed", /Last invitation or reminder sent\s+September 21, 2026 10:15/

    events(:one).notification_logs.destroy_all
    get event_path(events(:one))
    assert_select "#last-emailed", /No invitation or reminder sent yet/
  end

  test "min_accepted is saved and shown on the event page and card" do
    sign_in_as users(:one)
    patch event_path(events(:one)), params: { event: { min_accepted: 3 } }
    assert_equal 3, events(:one).reload.min_accepted

    follow_redirect!
    assert_select "#min-accepted", /3/

    get root_path
    assert_select "#events .response-count", /1\/3/
  end

  test "respond_by is saved, shown, and validated against the event date" do
    sign_in_as users(:one)
    patch event_path(events(:one)), params: { event: { starts_at: 5.days.from_now.strftime("%Y-%m-%dT%H:%M"),
                                                        respond_by: 2.days.from_now.strftime("%Y-%m-%dT%H:%M") } }
    assert_redirected_to events(:one)
    assert events(:one).reload.respond_by.present?
    follow_redirect!
    assert_select "#respond-by"

    patch event_path(events(:one)), params: { event: { respond_by: 6.days.from_now.strftime("%Y-%m-%dT%H:%M") } }
    assert_response :unprocessable_entity
  end

  test "edit has Details and Invitees tabs, opening Details by default" do
    sign_in_as users(:one)
    get edit_event_path(events(:one))

    assert_select ".nav-tabs .nav-link", 2
    assert_select ".nav-link.active", text: "Details"
    assert_select "#details-pane.active form[action='#{event_path(events(:one))}']"
    assert_select "#invitees-pane:not(.active) #invitations"
  end

  test "edit opens the Invitees tab when asked" do
    sign_in_as users(:one)
    get edit_event_path(events(:one), tab: "invitees")

    assert_select ".nav-link.active", /Invitees/
    assert_select "#invitees-pane.active #invitations li", 1
  end

  test "show has Details and Invitees tabs with a read-only list of responses" do
    sign_in_as users(:one)
    get event_path(events(:one))

    assert_select ".nav-tabs .nav-link", 2
    assert_select ".nav-link.active", text: "Details"
    assert_select "#details-pane.active #reminders"
    assert_select "#invitees-pane:not(.active) #responses li", /Looking forward to it/
    assert_select "#responses button", 0
    assert_select "a[href=?]", edit_event_path(events(:one), tab: "invitees"), text: /Manage invitees/

    get event_path(events(:one), tab: "invitees")
    assert_select ".nav-link.active", /Invitees/
  end

  test "new has both tabs, with invitees available once the event exists" do
    sign_in_as users(:one)
    get new_event_path

    assert_select ".nav-tabs .nav-link", 2
    assert_select "#details-pane.active form[action='#{events_path}']"
    assert_select "#invitees-pane #invitees-placeholder"
  end
end

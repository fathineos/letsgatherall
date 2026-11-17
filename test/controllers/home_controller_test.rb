require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "requires authentication" do
    get root_path
    assert_redirected_to new_session_path
  end

  test "lists the user's events as cards with date and response counts" do
    sign_in_as users(:one)
    events(:one).invite("a@example.com b@example.com", inviter: users(:one))

    travel_to Time.zone.local(2026, 9, 30) do
      get root_path
    end

    assert_response :success
    assert_select "#events .card", 1
    assert_select ".card", text: /Birthday Party/ do
      assert_select "time", I18n.l(events(:one).starts_at, format: :long)
      { "Invited" => 3, "Accepted" => 1, "Declined" => 0, "Tentative" => 0 }.each do |label, count|
        assert_select ".response-count[title='#{label}']", /\A\s*#{label}:\s+#{count}\s*\z/
      end
      assert_select ".response-count.text-success .bi-check-circle"
      assert_select ".response-count.text-danger .bi-x-circle"
      assert_select ".response-count.text-orange .bi-question-circle"
      assert_select ".badge.text-bg-danger", false
    end
    assert_select ".card", text: /Team Offsite/, count: 0
  end

  test "marks past events as expired and lists them after upcoming ones" do
    sign_in_as users(:one)
    upcoming = users(:one).created_events.create!(name: "Later", starts_at: Time.zone.local(2026, 12, 1))

    travel_to Time.zone.local(2026, 11, 15) do
      get root_path
    end

    assert_select "#events .card-title", 2 do |titles|
      assert_equal [ upcoming.name, events(:one).name ], titles.map { |title| title.text.strip }
    end
    assert_select ".card", text: /Birthday Party/ do
      assert_select ".card-subtitle .badge.text-bg-danger", "Expired"
      assert_select "form[action='#{event_path(events(:one))}'] input[name='_method'][value='delete']"
      assert_select "form button .bi-trash"
    end
    assert_select ".card", text: /Later/ do
      assert_select ".badge", false
      assert_select "a[href=?]", edit_event_path(upcoming, tab: "invitees"), text: /Add invitees/
      assert_select ".response-count", false
    end
  end

  test "shows an empty state without events" do
    sign_in_as users(:one)
    users(:one).created_events.destroy_all

    get root_path
    assert_select "#events", false
    assert_select "p", /haven't created any events/
  end

  test "shows a bell next to the title of events with repeating reminders" do
    sign_in_as users(:one)
    with_bell = users(:one).created_events.create!(name: "Reminded", starts_at: 1.day.from_now,
                                                   notifications_repeat: true, notification_interval: 48)

    get root_path
    assert_select "#events .reminder-bell", 1
    assert_select ".card-title", text: /Reminded/ do
      assert_select ".reminder-bell[title='Reminders every 2 days'] .bi-bell-fill"
    end

    get event_path(with_bell)
    assert_select "h1 .reminder-bell"

    get event_path(events(:one))
    assert_select "h1 .reminder-bell", false
  end

  test "marks events cancelled when the deadline passed without enough yes answers" do
    sign_in_as users(:one)
    event = users(:one).created_events.first
    event.update!(starts_at: 3.days.from_now, min_accepted: 2, respond_by: 1.day.from_now)
    event.invitations.destroy_all
    event.invite("a@example.com b@example.com", inviter: users(:one))

    get root_path
    assert_select "#events .badge", text: "Cancelled", count: 0

    travel_to 2.days.from_now do
      get root_path
      assert_select "#events .badge", text: "Cancelled", count: 1

      event.invitations.each { _1.update!(status: "yes") }
      get root_path
      assert_select "#events .badge", text: "Cancelled", count: 0
    end
  end
end

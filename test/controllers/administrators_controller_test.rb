require "test_helper"

class AdministratorsControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper
  include ActiveJob::TestHelper

  setup do
    @event = events(:one)
    @maya = register("Maya Lopez", "maya_l", "maya@example.org", phone: "5551234567")
  end

  def register(name, username, email, phone: nil)
    User.register(name: name, username: username, email: email, phone: phone,
                  password: "password123", password_confirmation: "password123")
  end

  test "changing administrators requires authentication" do
    assert_no_difference "EventAdministration.count" do
      post event_administrators_path(@event), params: { contacts: "maya_l" }
    end
    assert_redirected_to new_session_path
  end

  test "the creator adds administrators by username, email or phone" do
    sign_in_as users(:one)
    register("Nina Park", "nina_p", "nina@example.org")
    register("Omar Reed", "omar_r", "omar@example.org", phone: "5557654321")

    assert_difference -> { @event.event_administrations.count }, 3 do
      post event_administrators_path(@event), params: { contacts: "Maya_L, nina@example.org (555)765-4321" }
    end

    assert_redirected_to edit_event_path(@event, tab: "administrators")
    assert_equal "Added 3 administrators.", flash[:notice]
    assert_nil flash[:alert]
  end

  test "nobody is added twice and unusable text is reported" do
    sign_in_as users(:one)
    @event.add_administrators("maya_l")

    assert_no_difference [ "EventAdministration.count", "User.count" ] do
      assert_no_enqueued_emails do
        post event_administrators_path(@event), params: { contacts: "maya@example.org #{users(:one).email} nobody -" }
      end
    end

    assert_includes flash[:alert], "Already an administrator: maya@example.org and #{users(:one).email}."
    assert_includes flash[:alert], "Not valid usernames, email addresses or 10-digit phone numbers: nobody and -."
  end

  test "a registered administrator is emailed a link to the event" do
    perform_enqueued_jobs { @event.add_administrators("maya_l") }

    mail = ActionMailer::Base.deliveries.last
    assert_equal [ "maya@example.org" ], mail.to
    assert_equal [ users(:one).email ], mail.reply_to
    assert_equal "You're an administrator of Birthday Party", mail.subject
    [ mail.text_part, mail.html_part ].each do |part|
      assert_includes part.body.to_s, "http://example.com/events/#{@event.id}"
      assert_not_includes part.body.to_s, "sign_up"
    end
    assert_empty Sms.adapter.deliveries
  end

  test "an administrator added by phone number is told by text message" do
    perform_enqueued_jobs { assert_no_enqueued_emails { @event.add_administrators("(555)123-4567") } }

    delivery = Sms.adapter.deliveries.sole
    assert_equal "5551234567", delivery[:to]
    assert_includes delivery[:body], "You're now admin of Birthday Party."
    assert_includes delivery[:body], "http://example.com/events/#{@event.id}"
  end

  test "an unknown email is added and asked to sign up, gaining access once registered" do
    sign_in_as users(:one)

    perform_enqueued_jobs do
      assert_difference [ "User.count", "EventAdministration.count" ], 1 do
        post event_administrators_path(@event), params: { contacts: "new@example.org" }
      end
    end

    assert_equal "Added 1 administrator.", flash[:notice]
    body = ActionMailer::Base.deliveries.last.text_part.body.to_s
    assert_includes body, "To get administrator privileges, sign up with this email address (new@example.org)"
    assert_includes body, "http://example.com/sign_up"

    get edit_event_path(@event, tab: "administrators")
    assert_select "#administrators li.invitee-unregistered", /new@example.org/

    newcomer = register("New Person", "newcomer", "new@example.org")
    assert_includes newcomer.managed_events, @event
  end

  test "an unknown phone number is texted to sign up, gaining access once registered with it" do
    perform_enqueued_jobs { @event.add_administrators("5550001111") }

    body = Sms.adapter.deliveries.sole[:body]
    assert_includes body, "To get access, sign up with 5550001111: http://example.com/sign_up"

    newcomer = register("New Person", "newcomer", "new@example.org", phone: "5550001111")
    assert_includes newcomer.managed_events, @event
  end

  test "ten digits are a phone number, not another user's username" do
    impostor = register("Impostor", "5559998888", "impostor@example.org")

    @event.add_administrators("5559998888")

    assert_not_includes impostor.managed_events, @event
    assert_equal "5559998888", @event.event_administrations.sole.user.phone
  end

  test "the creator removes an administrator" do
    sign_in_as users(:one)
    @event.add_administrators("maya_l")

    assert_difference -> { @event.event_administrations.count }, -1 do
      delete event_administrator_path(@event, @event.event_administrations.sole)
    end

    assert_redirected_to edit_event_path(@event, tab: "administrators")
    assert_equal "Removed maya@example.org.", flash[:notice]
    sign_in_as @maya
    get event_path(@event)
    assert_response :not_found
  end

  test "an administrator manages the event and its invitees" do
    @event.add_administrators("maya_l")
    sign_in_as @maya

    get root_path
    assert_select "#events", /Birthday Party/
    assert_select "#events form[action=?]", event_path(@event), 0

    get edit_event_path(@event)
    assert_response :success
    patch event_path(@event), params: { event: { name: "Renamed" } }
    assert_equal "Renamed", @event.reload.name

    get event_invitee_search_path(@event), params: { q: "creator" }
    assert_response :success
    assert_difference -> { @event.invitations.count }, 1 do
      post event_invitations_path(@event), params: { emails: "guest@example.com" }
    end
    assert_equal @maya, @event.invitations.order(:id).last.inviter
  end

  test "an administrator can't delete the event or change who administers it" do
    @event.add_administrators("maya_l")
    register("Nina Park", "nina_p", "nina@example.org")
    sign_in_as @maya

    assert_no_difference [ "Event.count", "EventAdministration.count" ] do
      delete event_path(@event)
      assert_response :not_found
      post event_administrators_path(@event), params: { contacts: "nina_p" }
      assert_response :not_found
      delete event_administrator_path(@event, @event.event_administrations.sole)
      assert_response :not_found
    end
    get event_administrator_search_path(@event), params: { q: "nina" }
    assert_response :not_found

    get edit_event_path(@event, tab: "administrators")
    assert_select "#administrators-pane.active #administrators li", 2
    assert_select "#administrators-pane form", 0

    get event_path(@event)
    assert_select "a", { text: /Manage administrators/, count: 0 }
  end

  test "edit lists the creator first with a search field and remove buttons" do
    sign_in_as users(:one)
    @event.add_administrators("maya_l")
    get edit_event_path(@event, tab: "administrators")

    assert_select ".nav-link.active", /Administrators\s+2/
    assert_select "form[data-controller=user-search] input[name=contacts][data-user-search-target=input]"
    assert_select "#administrators li", 2
    assert_select "#administrators li:first-child", /Creator One.*Creator/m
    assert_select "#administrators li:first-child button", 0
    assert_select "#administrators li:last-child form[action=?] button",
                  event_administrator_path(@event, @event.event_administrations.sole)
  end

  test "show lists the administrators without changing them" do
    sign_in_as users(:one)
    @event.add_administrators("maya_l")
    get event_path(@event, tab: "administrators")

    assert_select "#administrators-pane.active #administrators li", 2
    assert_select "#administrators li:first-child", /Creator One/
    assert_select "#administrators button", 0
    assert_select "a[href=?]", edit_event_path(@event, tab: "administrators"), text: /Manage administrators/
  end

  test "new shows you as the creator" do
    sign_in_as users(:one)
    get new_event_path

    assert_select "#administrators li", 1
    assert_select "#administrators li", /Creator One/
    assert_select "#administrators-placeholder"
  end

  test "search offers other users, with or without an account" do
    sign_in_as users(:one)
    User.create!(name: "Guest Example", email: "guest@example.org")
    search = -> do
      get event_administrator_search_path(@event), params: { q: "example" }
      response.parsed_body.map { _1["email"] }.sort
    end

    assert_equal [ "guest@example.org", "invitee@example.com", "maya@example.org" ], search.call

    @event.add_administrators("maya_l")
    assert_equal [ "guest@example.org", "invitee@example.com" ], search.call
  end
end

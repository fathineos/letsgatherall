require "test_helper"

class InviteeSearchesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @event = events(:one)
    @maya = User.register(name: "Maya Lopez", username: "maya_l", email: "maya@example.org",
                          password: "password123", password_confirmation: "password123")
  end

  def search(query, event: @event)
    get event_invitee_search_path(event), params: { q: query }
    response.parsed_body.map { _1["email"] }
  end

  test "requires authentication" do
    get event_invitee_search_path(@event), params: { q: "maya" }
    assert_redirected_to new_session_path
  end

  test "finds users by username, name or email, including ones without a password" do
    sign_in_as users(:one)

    assert_equal [ "maya@example.org" ], search("maya_l")
    assert_equal [ "maya@example.org" ], search("LOPEZ")
    assert_equal [ "maya@example.org" ], search("example.org")

    User.create!(name: "Nina Park", email: "nina@example.net")
    assert_equal [ "nina@example.net" ], search("nina")
  end

  test "doesn't offer yourself, invited users or short queries" do
    sign_in_as users(:one)

    assert_empty search("creator")
    assert_empty search("m")

    @event.invite("maya@example.org", inviter: users(:one))
    assert_empty search("maya")
  end

  test "treats percent signs and underscores literally" do
    sign_in_as users(:one)

    assert_empty search("m%a")
    assert_empty search("maya.l")
  end

  test "only works on your own events" do
    sign_in_as users(:one)

    get event_invitee_search_path(events(:two)), params: { q: "maya" }
    assert_response :not_found
  end

  test "event page offers the search field with an add button" do
    sign_in_as users(:one)
    get edit_event_path(@event, tab: "invitees")

    assert_select "form[data-controller=invitee-search] input[name=emails][data-invitee-search-target=input]"
    assert_select "form[data-controller=invitee-search] button", /Add/
  end
end

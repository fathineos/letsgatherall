require "test_helper"

# Needs Firefox; Selenium fetches geckodriver itself. Run with bin/rails test:system.
class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_firefox, screen_size: [ 1200, 1000 ]

  def sign_in_as(user, password: "password")
    visit new_session_path
    fill_in "Email or username", with: user.email
    fill_in "Password", with: password
    click_button "Sign in"
    assert_no_current_path new_session_path
  end
end

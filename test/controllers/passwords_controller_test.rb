require "test_helper"

class PasswordsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = users(:one) }

  test "new" do
    get new_password_path
    assert_response :success
  end

  test "create" do
    post passwords_path, params: { email: @user.email }
    assert_enqueued_email_with PasswordsMailer, :reset, args: [ @user ]
    assert_redirected_to new_session_path

    follow_redirect!
    assert_notice "reset instructions sent"
  end

  test "create for an unknown email redirects but sends no mail" do
    post passwords_path, params: { email: "missing-user@example.com" }
    assert_enqueued_emails 0
    assert_redirected_to new_session_path

    follow_redirect!
    assert_notice "reset instructions sent"
  end

  test "create for a password-less invitee sends no mail" do
    post passwords_path, params: { email: users(:two).email }
    assert_enqueued_emails 0
    assert_redirected_to new_session_path
  end

  test "edit" do
    get edit_password_path(@user.password_reset_token)
    assert_response :success
  end

  test "edit with invalid password reset token" do
    get edit_password_path("invalid token")
    assert_redirected_to new_password_path

    follow_redirect!
    assert_notice "reset link is invalid"
  end

  test "update" do
    sign_in_as @user

    assert_changes -> { @user.reload.password_digest } do
      put password_path(@user.password_reset_token), params: { password: "newpassword1", password_confirmation: "newpassword1" }
      assert_redirected_to new_session_path
    end

    assert @user.reload.authenticate("newpassword1")
    assert_empty @user.sessions
    follow_redirect!
    assert_notice "Password has been reset"
  end

  test "update with non matching passwords" do
    token = @user.password_reset_token
    assert_no_changes -> { @user.reload.password_digest } do
      put password_path(token), params: { password: "newpassword1", password_confirmation: "different" }
      assert_response :unprocessable_entity
    end

    assert_notice "Password confirmation"
  end

  test "update with a blank or too short password" do
    token = @user.password_reset_token
    assert_no_changes -> { @user.reload.password_digest } do
      put password_path(token), params: { password: "", password_confirmation: "" }
      assert_response :unprocessable_entity
      put password_path(token), params: { password: "short", password_confirmation: "short" }
      assert_response :unprocessable_entity
    end
  end

  test "token stops working after the password changes" do
    token = @user.password_reset_token
    @user.update!(password: "anotherpass1")

    get edit_password_path(token)
    assert_redirected_to new_password_path
  end

  private
    def assert_notice(text)
      assert_select "div", /#{text}/
    end
end

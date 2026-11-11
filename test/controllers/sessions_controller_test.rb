require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = users(:one) }

  test "new" do
    get new_session_path
    assert_response :success
    assert_select "a[href=?]", new_password_path, text: "Forgot password?"
  end

  test "sign_in path renders the sign in page" do
    get "/sign_in"
    assert_response :success
  end

  test "create with email" do
    post session_path, params: { login: @user.email, password: "password" }

    assert_redirected_to root_path
    assert cookies[:session_id]
  end

  test "create with username" do
    post session_path, params: { login: @user.username, password: "password" }

    assert_redirected_to root_path
    assert cookies[:session_id]
  end

  test "create with invalid credentials" do
    post session_path, params: { login: @user.email, password: "wrong" }

    assert_redirected_to new_session_path(login: @user.email)
    assert_nil cookies[:session_id]
  end

  test "an invitee without a password cannot sign in" do
    post session_path, params: { login: users(:two).email, password: "" }

    assert_nil cookies[:session_id]
  end

  test "destroy" do
    sign_in_as @user

    delete session_path

    assert_redirected_to new_session_path
    assert_empty cookies[:session_id]
  end
end

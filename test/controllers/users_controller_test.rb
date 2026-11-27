require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  def valid_params
    { user: { username: "newbie", name: "New User", email: "new@example.com",
              password: "s3cretpass", password_confirmation: "s3cretpass" } }
  end

  test "new" do
    get new_user_path
    assert_response :success
    assert_select "input[name='user[username]']"
    assert_select "input[name='user[name]']"
    assert_select "input[name='user[email]']"
    assert_select "input[name='user[password]']"
    assert_select "input[name='user[phone]']:not([required])"
  end

  test "create signs the user up and in" do
    assert_difference "User.count", 1 do
      post users_path, params: valid_params
    end

    assert_redirected_to root_path
    assert cookies[:session_id]
  end

  test "create with invalid data re-renders the form" do
    assert_no_difference "User.count" do
      post users_path, params: { user: valid_params[:user].merge(password_confirmation: "nope") }
    end

    assert_response :unprocessable_entity
    assert_select ".invalid-feedback"
    assert_nil cookies[:session_id]
  end

  test "create claims an invitee record" do
    assert_no_difference "User.count" do
      post users_path, params: { user: valid_params[:user].merge(email: users(:two).email) }
    end

    assert_redirected_to root_path
    assert users(:two).reload.password_set?
  end

  test "signed in users are redirected away from sign up" do
    sign_in_as users(:one)
    get new_user_path
    assert_redirected_to root_path
  end
end

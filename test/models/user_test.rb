require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "email must be unique" do
    duplicate = User.new(email: users(:one).email, name: "Someone Else")

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:email], "has already been taken"
  end

  def registration_attributes(overrides = {})
    { username: "newbie", name: "New User", email: "new@example.com",
      password: "s3cretpass", password_confirmation: "s3cretpass" }.merge(overrides)
  end

  test "invitees can exist without username or password" do
    assert users(:two).valid?
    assert User.new(email: "x@example.com").valid?
  end

  test "register creates a user" do
    user = User.register(registration_attributes)

    assert user.persisted?
    assert user.authenticate("s3cretpass")
  end

  test "register requires username, name and password" do
    user = User.register(registration_attributes(username: "", name: "", password: "", password_confirmation: ""))

    assert_not user.persisted?
    assert user.errors[:username].any?
    assert user.errors[:name].any?
    assert user.errors[:password].any?
  end

  test "register rejects short or mismatched passwords" do
    assert User.register(registration_attributes(password: "short", password_confirmation: "short")).errors[:password].any?
    assert User.register(registration_attributes(password_confirmation: "different1")).errors[:password_confirmation].any?
  end

  test "username is normalized, validated and unique case-insensitively" do
    assert_equal "newbie", User.register(registration_attributes(username: " NewBie ")).username
    assert User.register(registration_attributes(email: "b@example.com", username: "NEWBIE")).errors[:username].any?
    assert User.register(registration_attributes(email: "c@example.com", username: "no spaces!")).errors[:username].any?
  end

  test "register claims an existing invitee record" do
    invitee = users(:two)

    user = User.register(registration_attributes(email: invitee.email.upcase))

    assert_equal invitee, user
    assert user.reload.authenticate("s3cretpass")
    assert_equal "newbie", user.username
  end

  test "register does not take over an account that already has a password" do
    user = User.register(registration_attributes(email: users(:one).email))

    assert_not user.persisted?
    assert_includes user.errors[:email], "has already been taken"
    assert_not users(:one).reload.authenticate("s3cretpass")
  end

  test "authenticate_by_login accepts email or username" do
    assert_equal users(:one), User.authenticate_by_login("creator@example.com", "password")
    assert_equal users(:one), User.authenticate_by_login("Creator_One", "password")
  end

  test "authenticate_by_login rejects bad passwords, unknown logins and password-less users" do
    assert_not User.authenticate_by_login("creator@example.com", "wrong")
    assert_not User.authenticate_by_login("nobody", "password")
    assert_not User.authenticate_by_login(users(:two).email, "password")
  end

  test "phone is optional but must be exactly 10 digits" do
    user = users(:two)

    [ nil, "", "5551234567", "(555) 123-4567", "555.123.4567" ].each do |phone|
      user.phone = phone
      assert user.valid?, "#{phone.inspect} should be valid"
    end
    [ "555123456", "55512345678", "555123456a", "+15551234567" ].each do |phone|
      user.phone = phone
      assert_not user.valid?, "#{phone.inspect} should be invalid"
      assert_includes user.errors[:phone], "must be exactly 10 digits"
    end
  end

  test "phone separators are dropped and blank becomes nil" do
    assert_equal "5551234567", User.new(phone: "(555) 123-4567").phone
    assert_nil User.new(phone: "  ").phone
  end

  test "phone must be unique" do
    users(:two).update!(phone: "5551234567")
    duplicate = User.new(email: "x@example.com", phone: "555-123-4567")

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:phone], "has already been taken"
  end

  test "a user needs an email or a phone, and registering needs an email" do
    assert User.new(phone: "5551234567").valid?
    assert_not User.new(name: "Nobody").valid?
    assert_includes User.register(registration_attributes(email: "", phone: "5551234567")).errors[:email], "can't be blank"
  end

  test "register claims a phone-only invitee with the same number" do
    invitee = User.create!(phone: "5551234567")
    user = User.register(registration_attributes(phone: "555-123-4567"))

    assert_equal invitee, user
    assert user.authenticate("s3cretpass")
    assert_equal "new@example.com", user.email
  end
end

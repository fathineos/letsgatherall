require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "email must be unique" do
    duplicate = User.new(email: users(:one).email, name: "Someone Else")

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:email], "has already been taken"
  end
end

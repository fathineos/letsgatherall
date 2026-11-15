require "test_helper"

class InvitationTest < ActiveSupport::TestCase
  test "generates a token automatically" do
    invitation = Invitation.create!(
      event: events(:two),
      invitee: users(:two),
      inviter: users(:one),
      status: "yes"
    )

    assert invitation.token.present?
  end

  test "an invitee can only be invited once per event" do
    duplicate = Invitation.new(event: events(:one), invitee: users(:two), inviter: users(:one))

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:invitee_id], "is already invited"
  end

  test "rejects an invalid status" do
    invitation = invitations(:one)

    assert_raises(ArgumentError) { invitation.status = "maybe" }
  end

  test "requires an inviter" do
    invitation = Invitation.new(event: events(:one), invitee: users(:two), status: "yes")

    assert_not invitation.valid?
    assert_includes invitation.errors[:inviter], "must exist"
  end
end

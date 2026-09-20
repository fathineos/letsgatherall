require "test_helper"

class InvitationTest < ActiveSupport::TestCase
  test "generates a token automatically" do
    invitation = Invitation.create!(
      event: events(:one),
      invitee: users(:two),
      inviter: users(:one),
      status: "yes"
    )

    assert invitation.token.present?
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

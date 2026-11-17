require "test_helper"

class InvitationTest < ActiveSupport::TestCase
  include ActionMailer::TestHelper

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

  # Event two has one invitation (tentative); a second invitee makes two.
  def minimum_event(min_accepted: 2)
    event = events(:one)
    event.update!(starts_at: 1.week.from_now, min_accepted: min_accepted)
    event
  end

  test "emails every invitee when the minimum is reached" do
    event = minimum_event
    other = event.invitations.create!(invitee: users(:one), inviter: users(:one))

    assert_enqueued_emails 2 do
      other.respond("yes")
    end
  end

  test "emails every invitee when a yes is withdrawn and the minimum is lost" do
    event = minimum_event
    other = event.invitations.create!(invitee: users(:one), inviter: users(:one), status: "yes")

    assert_enqueued_emails 2 do
      other.respond("no")
    end
  end

  test "stays quiet when the minimum is not crossed" do
    event = minimum_event(min_accepted: 3)
    other = event.invitations.create!(invitee: users(:one), inviter: users(:one))

    assert_no_enqueued_emails { other.respond("yes") }
    assert_no_enqueued_emails { other.respond("tentative") }
  end

  test "stays quiet without a minimum or once the event has ended" do
    event = minimum_event(min_accepted: nil)
    other = event.invitations.create!(invitee: users(:one), inviter: users(:one))
    assert_no_enqueued_emails { other.respond("yes") }

    event.update!(min_accepted: 1, starts_at: 1.week.ago)
    other.respond("no")
    assert_no_enqueued_emails { other.respond("yes") }
  end
end

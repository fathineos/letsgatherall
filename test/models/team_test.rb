require "test_helper"

class TeamTest < ActiveSupport::TestCase
  def build(name, owner: users(:one), members: [ users(:two) ])
    Team.new(owner: owner, name: name).tap do |team|
      members.each { |user| team.team_memberships.build(user: user) }
    end
  end

  test "needs a name without separators and at least one member" do
    assert build("Football friends").valid?
    assert_not build(" ").valid?
    assert_includes build("A, B").tap(&:valid?).errors[:name], "can't contain commas or semicolons"
    assert_not build("A; B").valid?
    assert_not build("x" * 41).valid?
    assert_includes build("Empty", members: []).tap(&:valid?).errors[:team_memberships], "need at least one person"
  end

  test "names are unique per owner, ignoring case and spaces" do
    build("Football  friends").save!

    assert_equal "Football friends", users(:one).teams.sole.name
    assert_not build("football FRIENDS").valid?
    assert build("football friends", owner: users(:two), members: [ users(:one) ]).valid?
    assert_equal users(:one).teams.sole, users(:one).teams.named("  FOOTBALL friends ")
  end

  test "contacts are each member's email, or phone for those reached by SMS" do
    texter = User.create!(phone: "5551234567")
    team = build("Mixed", members: [ users(:two) ])
    team.team_memberships.build(user: texter, channel: "sms")
    team.save!

    assert_equal [ "invitee@example.com", "5551234567" ], team.contacts
  end
end

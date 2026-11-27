require "test_helper"

class InvitationsControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  setup { @event = events(:one) }

  test "create requires authentication" do
    assert_no_difference "Invitation.count" do
      post event_invitations_path(@event), params: { emails: "a@example.com" }
    end
    assert_redirected_to new_session_path
  end

  test "create adds many invitees at once" do
    sign_in_as users(:one)

    assert_enqueued_emails 3 do
      assert_difference -> { @event.invitations.count } => 3, -> { User.count } => 2 do
        post event_invitations_path(@event),
             params: { emails: "Anna@Example.com, ben@example.com\n#{users(:one).email}" }
      end
    end
    assert_enqueued_email_with EventMailer, :invitation, args: [ @event.invitations.last ]
    assert_equal 3, @event.notification_logs.where(notification_type: "invitation").count

    assert_redirected_to edit_event_path(@event, tab: "invitees")
    assert_equal "Added 3 invitees.", flash[:notice]
    assert_nil flash[:alert]
    assert @event.invitations.all? { |invitation| invitation.inviter == users(:one) }
    assert_not User.find_by(email: "anna@example.com").password_set?
  end

  test "create reports duplicates and invalid addresses" do
    sign_in_as users(:one)

    assert_enqueued_emails 1 do
      assert_difference "Invitation.count", 1 do
        post event_invitations_path(@event),
             params: { emails: "#{users(:two).email}; not-an-email new@example.com new@example.com" }
      end
    end

    assert_equal "Added 1 invitee.", flash[:notice]
    assert_includes flash[:alert], "Already invited: #{users(:two).email}."
    assert_includes flash[:alert], "Not valid email addresses or 10-digit phone numbers: not-an-email."
  end

  test "create with nothing to add shows an alert" do
    sign_in_as users(:one)

    assert_no_difference "Invitation.count" do
      post event_invitations_path(@event), params: { emails: " , " }
    end
    assert_equal "Enter at least one email address or phone number.", flash[:alert]
  end

  test "create is limited to the creator's events" do
    sign_in_as users(:one)

    assert_no_difference "Invitation.count" do
      post event_invitations_path(events(:two)), params: { emails: "a@example.com" }
    end
    assert_response :not_found
  end

  test "resend emails an invitee who hasn't responded and logs it" do
    sign_in_as users(:one)
    @event.invite("anna@example.com", inviter: users(:one))
    invitation = @event.invitations.last

    travel 1.day
    freeze_time
    assert_enqueued_emails 1 do
      post resend_event_invitation_path(@event, invitation)
    end

    assert_enqueued_email_with EventMailer, :invitation, args: [ invitation ]
    assert_redirected_to edit_event_path(@event, tab: "invitees")
    assert_equal "Invitation sent to anna@example.com.", flash[:notice]
    assert_equal 2, invitation.notification_logs.where(notification_type: "invitation").count
    assert_equal Time.current, @event.last_emailed_at
  end

  test "resend does nothing for an invitee who has responded" do
    sign_in_as users(:one)

    assert_no_enqueued_emails do
      post resend_event_invitation_path(@event, invitations(:one))
    end
    assert_equal "#{users(:two).email} has already responded.", flash[:alert]
  end

  test "resend is limited to the creator's events" do
    sign_in_as users(:one)

    assert_no_enqueued_emails do
      post resend_event_invitation_path(events(:two), invitations(:two))
    end
    assert_response :not_found
  end

  test "event page offers to send the invitation only to invitees without a response" do
    sign_in_as users(:one)
    post event_invitations_path(@event), params: { emails: "anna@example.com" }
    get edit_event_path(@event, tab: "invitees")

    assert_select "#invitations li", 2
    assert_select "#invitations li form[action$=resend] button", 1
    assert_select "li", text: /anna@example.com/ do
      assert_select "button", text: /Send invitation/
    end
  end

  test "event page colours invitees by whether they have an account" do
    sign_in_as users(:one)
    post event_invitations_path(@event), params: { emails: users(:one).email }
    get edit_event_path(@event, tab: "invitees")

    assert_select "#invitations li", 2
    assert_select "li.invitee-registered", text: /#{users(:one).email}/
    assert_select "li.invitee-unregistered", text: /#{users(:two).email}/
    assert_select "li.invitee-unregistered .badge", "Yes"
    assert_select "li.invitee-registered .badge", "No response"
  end

  test "create accepts a single picked email" do
    sign_in_as users(:one)

    assert_difference -> { @event.invitations.count }, 1 do
      post event_invitations_path(@event), params: { emails: "picked@example.com" }
    end
  end

  test "destroy removes an invitee" do
    sign_in_as users(:one)
    invitation = invitations(:one)

    assert_difference -> { @event.invitations.count }, -1 do
      delete event_invitation_path(@event, invitation)
    end

    assert_redirected_to edit_event_path(@event, tab: "invitees")
    assert_equal "Removed #{users(:two).email}.", flash[:notice]
  end

  test "destroy tells the others when removing a yes drops the event below its minimum" do
    sign_in_as users(:one)
    @event.update!(starts_at: 1.week.from_now, min_accepted: 1)
    @event.invitations.create!(invitee: users(:one), inviter: users(:one))

    assert_enqueued_emails 1 do
      delete event_invitation_path(@event, invitations(:one))
    end
    assert_enqueued_email_with EventMailer, :minimum_lost, args: [ @event.invitations.sole ]
  end

  test "destroy requires authentication and your own event" do
    assert_no_difference "Invitation.count" do
      delete event_invitation_path(@event, invitations(:one))
    end
    assert_redirected_to new_session_path

    sign_in_as users(:one)
    assert_no_difference "Invitation.count" do
      delete event_invitation_path(events(:two), invitations(:two))
    end
    assert_response :not_found
  end

  test "event page has a remove button for each invitee" do
    sign_in_as users(:one)
    get edit_event_path(@event, tab: "invitees")

    assert_select "#invitations li form[action=?] button", event_invitation_path(@event, invitations(:one))
  end
end

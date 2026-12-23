# Free-text messages from the event's organisers to its invitees.
class MessagesController < ApplicationController
  # Two SMS at most, so long notes don't turn into a string of texts.
  MAX_LENGTH = 300

  def create
    event = Current.user.managed_events.find(params[:event_id])
    text = params[:text].to_s.strip
    recipients = recipients_in(event)

    if (problem = problem_with(text, recipients))
      redirect_to invitees_tab(event), alert: problem, flash: { message_text: text }
    else
      count = recipients.count
      event.announce(text, sender: Current.user, to: recipients)
      redirect_to invitees_tab(event), notice: "Message sent to #{helpers.pluralize(count, "invitee")}."
    end
  end

  private
    # The invitations picked in the To field: people, and the "Not responded"
    # group, worked out now so it includes anyone who hasn't answered yet. All
    # of them when the field is left as All; nil when something was typed there
    # but nobody was picked.
    def recipients_in(event)
      ids = Array(params[:invitation_ids]).compact_blank
      not_responded = Array(params[:groups]).include?("not_responded")

      if ids.any? || not_responded
        picked = event.invitations.where(id: ids)
        return not_responded ? picked.or(event.invitations.where(status: nil)) : picked
      end

      event.invitations if params[:recipients].blank? || params[:recipients].to_s.strip.casecmp?("all")
    end

    def problem_with(text, recipients)
      if text.blank?
        "Write a message to send."
      elsif text.length > MAX_LENGTH
        "The message is too long (#{text.length} characters, at most #{MAX_LENGTH})."
      elsif recipients.nil?
        "Choose who to send it to from the list, or leave All."
      elsif recipients.none?
        "There is nobody to send it to."
      end
    end

    def invitees_tab(event)
      edit_event_path(event, tab: "invitees")
    end
end

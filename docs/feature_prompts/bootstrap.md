I want to create service letsgatherall.
This service will allow users to create events with invite people to respond if they will join.
The invitees will be notified to respond.
The creator of the event will choose if notifications will be repeated or not and their intervals.
The creator will also set the name of the event, the description and the location.
Anyone can be a creator and the creator will be the administrator of the event.
The creator can also set other co-administrators.
Invitees will be notified with a link. The link should redirect them to the application with a Yes/No/Tentative response with optional reasoning.
Invitees can change their response (presence).
The creator should be notified about updates.

# Technology
- Ruby on rails
- Bootstrap
- Hotwire
- sqlite
- Docker

# Models

## User
- id, email, name, password_digest (nullable — only set for users who sign in as creators/admins)
- Invitees always get a User record (found-or-created by email), even though they never sign in. This lets the same person be reused as an invitee across future events.

## Event
- id, name, description, location, creator_id (User, optional — nullified if the creator user is deleted, event stays), notifications_repeat (boolean), notification_interval, starts_at (datetime, optional), duration_minutes (integer, optional)

## EventAdministration
- Join table for co-administrators (no role distinction — creator is tracked on Event itself)
- event_id, user_id

## Invitation
- event_id, invitee_id (User), inviter_id (User — who sent the invite), token (for the response link), status (yes/no/tentative), reasoning, responded_at

## NotificationLog
- event_id, invitation_id (nullable), notification_type, sent_at

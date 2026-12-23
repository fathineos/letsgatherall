# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_23_190000) do
  create_table "event_administrations", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "event_id", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["event_id", "user_id"], name: "index_event_administrations_on_event_id_and_user_id", unique: true
    t.index ["event_id"], name: "index_event_administrations_on_event_id"
    t.index ["user_id"], name: "index_event_administrations_on_user_id"
  end

  create_table "events", force: :cascade do |t|
    t.datetime "cancellation_notified_at"
    t.datetime "created_at", null: false
    t.integer "creator_id"
    t.text "description"
    t.integer "duration_minutes"
    t.string "location"
    t.integer "min_accepted"
    t.string "name"
    t.integer "notification_interval"
    t.boolean "notifications_repeat"
    t.datetime "respond_by"
    t.datetime "starts_at"
    t.datetime "updated_at", null: false
    t.index ["creator_id"], name: "index_events_on_creator_id"
  end

  create_table "invitations", force: :cascade do |t|
    t.string "channel", default: "email", null: false
    t.datetime "created_at", null: false
    t.integer "event_id", null: false
    t.integer "invitee_id", null: false
    t.integer "inviter_id", null: false
    t.text "reasoning"
    t.datetime "responded_at"
    t.string "status"
    t.string "token"
    t.datetime "updated_at", null: false
    t.index ["event_id", "invitee_id"], name: "index_invitations_on_event_id_and_invitee_id", unique: true
    t.index ["event_id"], name: "index_invitations_on_event_id"
    t.index ["invitee_id"], name: "index_invitations_on_invitee_id"
    t.index ["inviter_id"], name: "index_invitations_on_inviter_id"
    t.index ["token"], name: "index_invitations_on_token", unique: true
  end

  create_table "notification_logs", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "event_id", null: false
    t.integer "invitation_id"
    t.string "notification_type"
    t.datetime "sent_at"
    t.datetime "updated_at", null: false
    t.index ["event_id"], name: "index_notification_logs_on_event_id"
    t.index ["invitation_id"], name: "index_notification_logs_on_invitation_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "ip_address"
    t.datetime "updated_at", null: false
    t.string "user_agent"
    t.integer "user_id", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "team_memberships", force: :cascade do |t|
    t.string "channel", default: "email", null: false
    t.datetime "created_at", null: false
    t.integer "team_id", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["team_id", "user_id"], name: "index_team_memberships_on_team_id_and_user_id", unique: true
    t.index ["team_id"], name: "index_team_memberships_on_team_id"
    t.index ["user_id"], name: "index_team_memberships_on_user_id"
  end

  create_table "teams", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.integer "owner_id", null: false
    t.datetime "updated_at", null: false
    t.index "owner_id, LOWER(name)", name: "index_teams_on_owner_id_and_lower_name", unique: true
    t.index ["owner_id"], name: "index_teams_on_owner_id"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email"
    t.string "name"
    t.string "password_digest"
    t.string "phone"
    t.datetime "updated_at", null: false
    t.string "username"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["phone"], name: "index_users_on_phone", unique: true
    t.index ["username"], name: "index_users_on_username", unique: true
  end

  add_foreign_key "event_administrations", "events"
  add_foreign_key "event_administrations", "users"
  add_foreign_key "events", "users", column: "creator_id", on_delete: :nullify
  add_foreign_key "invitations", "events"
  add_foreign_key "invitations", "users", column: "invitee_id"
  add_foreign_key "invitations", "users", column: "inviter_id"
  add_foreign_key "notification_logs", "events"
  add_foreign_key "notification_logs", "invitations"
  add_foreign_key "sessions", "users"
  add_foreign_key "team_memberships", "teams"
  add_foreign_key "team_memberships", "users"
  add_foreign_key "teams", "users", column: "owner_id"
end

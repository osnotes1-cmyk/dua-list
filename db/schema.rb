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

ActiveRecord::Schema[8.1].define(version: 2026_11_20_012151) do
  create_table "dua_lists", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "title", null: false
    t.string "trip_type", default: "umrah", null: false
    t.date "trip_date"
    t.datetime "closes_at"
    t.string "slug", null: false
    t.integer "max_per_person", default: 3
    t.text "message"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "story"
    t.boolean "findable", default: true, null: false
    t.date "return_date"
    t.datetime "duas_purged_at"
    t.index ["slug"], name: "index_dua_lists_on_slug", unique: true
    t.index ["user_id"], name: "index_dua_lists_on_user_id"
  end

  create_table "dua_requests", force: :cascade do |t|
    t.integer "dua_list_id", null: false
    t.string "submitter_name"
    t.string "submitter_email"
    t.boolean "anonymous", default: false, null: false
    t.text "body", null: false
    t.integer "status", default: 0, null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "completed_by_id"
    t.string "submitter_phone"
    t.boolean "added_by_pilgrim", default: false, null: false
    t.index ["completed_by_id"], name: "index_dua_requests_on_completed_by_id"
    t.index ["dua_list_id", "status"], name: "index_dua_requests_on_dua_list_id_and_status"
    t.index ["dua_list_id"], name: "index_dua_requests_on_dua_list_id"
  end

  create_table "journal_entries", force: :cascade do |t|
    t.integer "user_id", null: false
    t.date "entry_date", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "entry_date"], name: "index_journal_entries_on_user_id_and_entry_date"
    t.index ["user_id"], name: "index_journal_entries_on_user_id"
  end

  create_table "list_memberships", force: :cascade do |t|
    t.integer "dua_list_id", null: false
    t.integer "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["dua_list_id", "user_id"], name: "index_list_memberships_on_dua_list_id_and_user_id", unique: true
    t.index ["dua_list_id"], name: "index_list_memberships_on_dua_list_id"
    t.index ["user_id"], name: "index_list_memberships_on_user_id"
  end

  create_table "notes", force: :cascade do |t|
    t.integer "dua_list_id", null: false
    t.string "author_name"
    t.boolean "anonymous", default: false, null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["dua_list_id"], name: "index_notes_on_dua_list_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "usage_counts", force: :cascade do |t|
    t.date "day", null: false
    t.string "event", null: false
    t.integer "count", default: 0, null: false
    t.index ["day", "event"], name: "index_usage_counts_on_day_and_event", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name"
    t.string "phone"
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
    t.index ["phone"], name: "index_users_on_phone"
  end

  add_foreign_key "dua_lists", "users"
  add_foreign_key "dua_requests", "dua_lists"
  add_foreign_key "dua_requests", "users", column: "completed_by_id"
  add_foreign_key "journal_entries", "users"
  add_foreign_key "list_memberships", "dua_lists"
  add_foreign_key "list_memberships", "users"
  add_foreign_key "notes", "dua_lists"
  add_foreign_key "sessions", "users"
end

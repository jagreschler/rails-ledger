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

ActiveRecord::Schema[8.1].define(version: 2026_12_25_023948) do
  create_table "accounts", force: :cascade do |t|
    t.string "name", null: false
    t.integer "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "stream_id", null: false
    t.datetime "closed_at"
    t.index ["stream_id"], name: "index_accounts_on_stream_id", unique: true
    t.index ["user_id"], name: "index_accounts_on_user_id"
  end

  create_table "domain_events", force: :cascade do |t|
    t.integer "user_id"
    t.string "stream_id", null: false
    t.string "stream_type", null: false
    t.string "event_type", null: false
    t.json "payload", null: false
    t.integer "sequence", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at", "id"], name: "index_domain_events_on_created_at_and_id"
    t.index ["user_id", "stream_type", "stream_id", "sequence"], name: "index_domain_events_on_user_and_stream_sequence", unique: true
    t.index ["user_id"], name: "index_domain_events_on_user_id"
  end

  create_table "domain_snapshots", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "stream_id", null: false
    t.string "stream_type", null: false
    t.integer "balance_cents", null: false
    t.integer "sequence", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "stream_type", "stream_id", "sequence"], name: "index_domain_snapshots_on_user_and_stream_sequence", unique: true
    t.index ["user_id"], name: "index_domain_snapshots_on_user_id"
  end

  create_table "entries", force: :cascade do |t|
    t.string "description", null: false
    t.integer "amount_cents", null: false
    t.integer "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "stream_id", null: false
    t.string "reversal_of_stream_id"
    t.datetime "reversal_initiated_at"
    t.date "occurred_on"
    t.string "import_stream_id"
    t.index ["account_id"], name: "index_entries_on_account_id"
    t.index ["reversal_of_stream_id"], name: "index_entries_on_reversal_of_stream_id"
    t.index ["stream_id"], name: "index_entries_on_stream_id", unique: true
  end

  create_table "imports", force: :cascade do |t|
    t.integer "account_id", null: false
    t.string "stream_id", null: false
    t.string "filename", null: false
    t.integer "created_entries_count", null: false
    t.datetime "imported_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_imports_on_account_id"
    t.index ["stream_id"], name: "index_imports_on_stream_id", unique: true
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "stream_id", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
    t.index ["stream_id"], name: "index_users_on_stream_id", unique: true
  end

  add_foreign_key "accounts", "users"
  add_foreign_key "domain_events", "users"
  add_foreign_key "domain_snapshots", "users"
  add_foreign_key "entries", "accounts"
  add_foreign_key "imports", "accounts"
  add_foreign_key "sessions", "users"
end

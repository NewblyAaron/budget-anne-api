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

ActiveRecord::Schema[8.1].define(version: 2026_08_13_120001) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "accounts", force: :cascade do |t|
    t.string "account_type", null: false
    t.decimal "balance", precision: 10, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.bigint "group_id", null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.index ["group_id"], name: "index_accounts_on_group_id"
  end

  create_table "categories", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "group_id", null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.index ["group_id", "name"], name: "index_categories_on_group_id_and_name", unique: true
  end

  create_table "groups", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "currency", null: false
    t.string "name", null: false
    t.jsonb "settings", default: {}, null: false
    t.datetime "updated_at", null: false
  end

  create_table "memberships", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "group_id", null: false
    t.string "role", default: "member", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["group_id"], name: "index_memberships_on_group_id"
    t.index ["user_id", "group_id"], name: "index_memberships_on_user_id_and_group_id", unique: true
    t.index ["user_id"], name: "index_memberships_on_user_id"
  end

  create_table "notifications", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.date "due_date"
    t.bigint "group_id", null: false
    t.text "message", null: false
    t.datetime "read_at"
    t.bigint "recurring_transaction_id"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["group_id"], name: "index_notifications_on_group_id"
    t.index ["read_at"], name: "index_notifications_on_read_at"
    t.index ["recurring_transaction_id"], name: "index_notifications_on_recurring_transaction_id"
    t.index ["user_id"], name: "index_notifications_on_user_id"
  end

  create_table "recurring_transactions", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.decimal "amount", precision: 10, scale: 2, null: false
    t.boolean "auto_logged", default: false, null: false
    t.bigint "category_id"
    t.datetime "created_at", null: false
    t.string "frequency", null: false
    t.bigint "group_id", null: false
    t.string "name", null: false
    t.date "next_due_date", null: false
    t.text "note"
    t.date "start_date", null: false
    t.bigint "to_account_id"
    t.string "transaction_type", default: "expense", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["account_id"], name: "index_recurring_transactions_on_account_id"
    t.index ["auto_logged"], name: "index_recurring_transactions_on_auto_logged"
    t.index ["category_id"], name: "index_recurring_transactions_on_category_id"
    t.index ["frequency"], name: "index_recurring_transactions_on_frequency"
    t.index ["group_id"], name: "index_recurring_transactions_on_group_id"
    t.index ["next_due_date"], name: "index_recurring_transactions_on_next_due_date"
    t.index ["to_account_id"], name: "index_recurring_transactions_on_to_account_id"
    t.index ["transaction_type"], name: "index_recurring_transactions_on_transaction_type"
    t.index ["user_id"], name: "index_recurring_transactions_on_user_id"
  end

  create_table "refresh_tokens", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "expires_at", null: false
    t.string "jti", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["jti"], name: "index_refresh_tokens_on_jti", unique: true
    t.index ["user_id"], name: "index_refresh_tokens_on_user_id"
  end

  create_table "transactions", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.decimal "amount", precision: 10, scale: 2, null: false
    t.bigint "category_id"
    t.datetime "created_at", null: false
    t.date "date", null: false
    t.bigint "group_id", null: false
    t.text "note"
    t.bigint "to_account_id"
    t.string "transaction_type", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["account_id"], name: "index_transactions_on_account_id"
    t.index ["category_id"], name: "index_transactions_on_category_id"
    t.index ["date"], name: "index_transactions_on_date"
    t.index ["group_id"], name: "index_transactions_on_group_id"
    t.index ["to_account_id"], name: "index_transactions_on_to_account_id"
    t.index ["transaction_type"], name: "index_transactions_on_transaction_type"
    t.index ["user_id"], name: "index_transactions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "display_name"
    t.string "email", null: false
    t.string "password_digest", null: false
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.datetime "updated_at", null: false
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "accounts", "groups", on_delete: :cascade
  add_foreign_key "categories", "groups", on_delete: :cascade
  add_foreign_key "memberships", "groups", on_delete: :cascade
  add_foreign_key "memberships", "users", on_delete: :cascade
  add_foreign_key "notifications", "groups", on_delete: :cascade
  add_foreign_key "notifications", "recurring_transactions", on_delete: :cascade
  add_foreign_key "notifications", "users", on_delete: :cascade
  add_foreign_key "recurring_transactions", "accounts", column: "to_account_id", on_delete: :cascade
  add_foreign_key "recurring_transactions", "accounts", on_delete: :cascade
  add_foreign_key "recurring_transactions", "categories", on_delete: :nullify
  add_foreign_key "recurring_transactions", "groups", on_delete: :cascade
  add_foreign_key "recurring_transactions", "users", on_delete: :cascade
  add_foreign_key "refresh_tokens", "users"
  add_foreign_key "transactions", "accounts", column: "to_account_id", on_delete: :cascade
  add_foreign_key "transactions", "accounts", on_delete: :cascade
  add_foreign_key "transactions", "categories", on_delete: :nullify
  add_foreign_key "transactions", "groups", on_delete: :cascade
  add_foreign_key "transactions", "users", on_delete: :cascade
end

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

ActiveRecord::Schema[8.1].define(version: 2026_12_03_154512) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "books", force: :cascade do |t|
    t.integer "serial_number", null: false
    t.string "title", null: false
    t.string "author", null: false
    t.string "status", default: "available", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["serial_number"], name: "index_books_on_serial_number", unique: true
    t.check_constraint "serial_number >= 100000 AND serial_number <= 999999", name: "books_serial_number_six_digits"
    t.check_constraint "status::text = ANY (ARRAY['available'::character varying, 'borrowed'::character varying]::text[])", name: "books_status_valid"
  end

  create_table "borrowings", force: :cascade do |t|
    t.bigint "book_id", null: false
    t.bigint "reader_id", null: false
    t.datetime "borrowed_at", null: false
    t.datetime "due_at", null: false
    t.datetime "returned_at"
    t.boolean "three_day_reminder_sent", default: false, null: false
    t.boolean "due_today_reminder_sent", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["book_id", "borrowed_at"], name: "index_borrowings_on_book_id_and_borrowed_at"
    t.index ["book_id"], name: "index_borrowings_on_active_book", unique: true, where: "(returned_at IS NULL)"
    t.index ["book_id"], name: "index_borrowings_on_book_id"
    t.index ["reader_id"], name: "index_borrowings_on_reader_id"
  end

  create_table "readers", force: :cascade do |t|
    t.integer "card_number", null: false
    t.string "name", null: false
    t.string "email", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((email)::text)", name: "index_readers_on_lower_email", unique: true
    t.index ["card_number"], name: "index_readers_on_card_number", unique: true
    t.check_constraint "card_number >= 100000 AND card_number <= 999999", name: "readers_card_number_six_digits"
  end

  create_table "versions", force: :cascade do |t|
    t.string "item_type", null: false
    t.bigint "item_id", null: false
    t.string "event", null: false
    t.string "whodunnit"
    t.text "object"
    t.text "object_changes"
    t.datetime "created_at"
    t.index ["created_at"], name: "index_versions_on_created_at"
    t.index ["item_type", "item_id"], name: "index_versions_on_item_type_and_item_id"
  end

  add_foreign_key "borrowings", "books"
  add_foreign_key "borrowings", "readers"
end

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

ActiveRecord::Schema[8.1].define(version: 2026_12_25_230000) do
  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "batches", force: :cascade do |t|
    t.integer "product_id", null: false
    t.decimal "quantity", precision: 12, scale: 3, null: false
    t.date "expiry_date"
    t.date "restocked_on", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_batches_on_product_id"
  end

  create_table "products", force: :cascade do |t|
    t.string "name", null: false
    t.string "searchable_name", null: false
    t.string "brand"
    t.string "barcode"
    t.string "package_size"
    t.string "unit", default: "unit", null: false
    t.string "source", default: "manual", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "minimum_stock", precision: 12, scale: 3
    t.index ["barcode"], name: "index_products_on_barcode", unique: true
    t.index ["searchable_name"], name: "index_products_on_searchable_name"
  end

  create_table "push_subscriptions", force: :cascade do |t|
    t.string "endpoint", null: false
    t.string "p256dh_key", null: false
    t.string "auth_key", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["endpoint"], name: "index_push_subscriptions_on_endpoint", unique: true
  end

  create_table "receipt_items", force: :cascade do |t|
    t.integer "receipt_id", null: false
    t.string "name", null: false
    t.string "code"
    t.decimal "quantity", precision: 12, scale: 3, null: false
    t.string "unit"
    t.decimal "unit_price", precision: 14, scale: 4, null: false
    t.decimal "total_price", precision: 12, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "barcode"
    t.decimal "discount", precision: 12, scale: 2, default: "0.0", null: false
    t.integer "product_id"
    t.index ["barcode"], name: "index_receipt_items_on_barcode"
    t.index ["product_id"], name: "index_receipt_items_on_product_id"
    t.index ["receipt_id"], name: "index_receipt_items_on_receipt_id"
  end

  create_table "receipts", force: :cascade do |t|
    t.string "access_key", null: false
    t.string "store_name"
    t.datetime "issued_at"
    t.decimal "total", precision: 12, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "address"
    t.boolean "detailed", default: false, null: false
    t.datetime "restocked_at"
    t.index ["access_key"], name: "index_receipts_on_access_key", unique: true
  end

  create_table "settings", force: :cascade do |t|
    t.integer "expiry_warning_window", default: 14, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "market_reminder_weekday", default: 6, null: false
    t.string "market_reminder_time", default: "09:00", null: false
    t.date "last_market_reminder_on"
  end

  create_table "shopping_list_items", force: :cascade do |t|
    t.integer "product_id"
    t.string "name"
    t.boolean "suggested", default: false, null: false
    t.datetime "bought_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_shopping_list_items_on_product_id"
  end

  create_table "stock_movements", force: :cascade do |t|
    t.integer "product_id", null: false
    t.integer "batch_id"
    t.string "kind", null: false
    t.decimal "quantity", precision: 12, scale: 3, null: false
    t.datetime "occurred_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["batch_id"], name: "index_stock_movements_on_batch_id"
    t.index ["product_id", "occurred_at"], name: "index_stock_movements_on_product_id_and_occurred_at"
    t.index ["product_id"], name: "index_stock_movements_on_product_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "batches", "products"
  add_foreign_key "receipt_items", "products", on_delete: :nullify
  add_foreign_key "receipt_items", "receipts"
  add_foreign_key "shopping_list_items", "products"
  add_foreign_key "stock_movements", "batches", on_delete: :nullify
  add_foreign_key "stock_movements", "products"
end

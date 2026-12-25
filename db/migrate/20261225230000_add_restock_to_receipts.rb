class AddRestockToReceipts < ActiveRecord::Migration[8.1]
  def change
    change_table :receipts, bulk: true do |t|
      t.string :address
      t.boolean :detailed, null: false, default: false
      t.datetime :restocked_at
    end

    change_table :receipt_items, bulk: true do |t|
      t.string :barcode, index: true
      t.decimal :discount, precision: 12, scale: 2, null: false, default: 0
      t.references :product, foreign_key: { on_delete: :nullify }
    end
  end
end

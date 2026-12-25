class CreateReceipts < ActiveRecord::Migration[8.1]
  def change
    create_table :receipts do |t|
      t.string :access_key, null: false, index: { unique: true }
      t.string :store_name
      t.datetime :issued_at
      t.decimal :total, precision: 12, scale: 2
      t.timestamps
    end

    create_table :receipt_items do |t|
      t.references :receipt, null: false, foreign_key: true
      t.string :name, null: false
      t.string :code
      t.decimal :quantity, precision: 12, scale: 3, null: false
      t.string :unit
      t.decimal :unit_price, precision: 14, scale: 4, null: false
      t.decimal :total_price, precision: 12, scale: 2, null: false
      t.timestamps
    end
  end
end

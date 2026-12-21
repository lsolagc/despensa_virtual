class CreateProducts < ActiveRecord::Migration[8.1]
  def change
    create_table :products do |t|
      t.string :name, null: false
      t.string :searchable_name, null: false
      t.string :brand
      t.string :barcode, index: { unique: true }
      t.string :package_size
      t.string :unit, null: false, default: "unit"
      t.string :source, null: false, default: "manual"

      t.timestamps
    end
    add_index :products, :searchable_name
  end
end

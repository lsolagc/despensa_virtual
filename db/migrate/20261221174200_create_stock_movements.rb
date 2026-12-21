class CreateStockMovements < ActiveRecord::Migration[8.1]
  def change
    create_table :stock_movements do |t|
      t.references :product, null: false, foreign_key: true
      t.references :batch, foreign_key: { on_delete: :nullify }
      t.string :kind, null: false
      t.decimal :quantity, precision: 12, scale: 3, null: false
      t.datetime :occurred_at, null: false

      t.timestamps
    end
    add_index :stock_movements, [ :product_id, :occurred_at ]
  end
end

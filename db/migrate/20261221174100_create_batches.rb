class CreateBatches < ActiveRecord::Migration[8.1]
  def change
    create_table :batches do |t|
      t.references :product, null: false, foreign_key: true
      t.decimal :quantity, precision: 12, scale: 3, null: false
      t.date :expiry_date
      t.date :restocked_on, null: false

      t.timestamps
    end
  end
end

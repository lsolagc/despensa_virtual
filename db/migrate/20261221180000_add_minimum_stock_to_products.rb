class AddMinimumStockToProducts < ActiveRecord::Migration[8.1]
  def change
    # Optional: a Product without a Minimum Stock is never Running Low.
    add_column :products, :minimum_stock, :decimal, precision: 12, scale: 3
  end
end

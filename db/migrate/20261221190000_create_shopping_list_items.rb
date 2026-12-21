class CreateShoppingListItems < ActiveRecord::Migration[8.1]
  def change
    create_table :shopping_list_items do |t|
      t.references :product, foreign_key: true
      t.string :name
      t.boolean :suggested, null: false, default: false
      t.datetime :bought_at
      t.timestamps
    end
  end
end

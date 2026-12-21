class ShoppingListsController < ApplicationController
  def show
    items = ShoppingList.items
    @to_buy, @bought = items.partition { |item| !item.bought? }
    @stocks = Batch.where(product_id: items.filter_map(&:product_id)).group(:product_id).sum(:quantity)
    @product_names = Product.order(:searchable_name).pluck(:name)
  end
end

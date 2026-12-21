module ShoppingListsHelper
  # Where "Dar entrada" leads for a bought item: scanning its Barcode, like
  # any Restock, or straight to the Restock form for a Product without one.
  def restock_path_for(item)
    if item.product && item.product.barcode.nil?
      new_product_batch_path(item.product)
    else
      product_lookup_path(shopping_list_item_id: item.id)
    end
  end
end

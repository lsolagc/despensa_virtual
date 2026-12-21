# Manual Items: added by name on the Shopping List or from a Product's page.
# Suggested Items come and go with the Pantry, see ShoppingList.
class ShoppingListItemsController < ApplicationController
  def create
    product = Product.find(params[:product_id]) if params[:product_id]
    item = ShoppingList.add(product: product, name: params.dig(:shopping_list_item, :name))

    if item.persisted?
      redirect_to shopping_list_path, notice: "#{item.name} está na lista."
    else
      redirect_back_or_to shopping_list_path, alert: item.errors.full_messages.to_sentence
    end
  end

  def destroy
    item = ShoppingListItem.find(params.expect(:id))

    if ShoppingList.remove(item)
      redirect_to shopping_list_path, notice: "#{item.name} saiu da lista.", status: :see_other
    else
      redirect_to shopping_list_path, alert: "Itens sugeridos saem da lista sozinhos quando o estoque volta.", status: :see_other
    end
  end
end

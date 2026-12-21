class BoughtShoppingListItemsController < ApplicationController
  def destroy
    ShoppingList.clear_bought
    redirect_to shopping_list_path, notice: "Comprados removidos da lista.", status: :see_other
  end
end

# Marking a Shopping List item as bought at the market, or taking the mark
# back after a mistaken tap.
class PurchasesController < ApplicationController
  before_action :set_item

  def create
    if ShoppingList.mark_bought(@item)
      redirect_to shopping_list_path, notice: t(".bought", name: @item.name)
    else
      redirect_to shopping_list_path, alert: @item.errors.full_messages.to_sentence
    end
  end

  def destroy
    if ShoppingList.unmark_bought(@item)
      redirect_to shopping_list_path, status: :see_other
    else
      redirect_to shopping_list_path, alert: @item.errors.full_messages.to_sentence, status: :see_other
    end
  end

  private
    def set_item
      @item = ShoppingListItem.find(params.expect(:shopping_list_item_id))
    end
end

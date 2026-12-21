# A typed or scanned Barcode goes to its Product's Restock when the
# Product is known; otherwise to the registration form, pre-filled from
# Open Food Facts when it knows the Barcode. Product Lookup decides which.
# Without a Barcode it shows the scanner, as "Dar entrada" for a bought
# Shopping List item does.
class ProductLookupsController < ApplicationController
  def show
    if params[:barcode].blank?
      @item = ShoppingListItem.find_by(id: params[:shopping_list_item_id])
      return
    end

    result = ProductLookup.call(params[:barcode])

    if result.known?
      redirect_to new_product_batch_path(result.product)
    else
      @product = result.product
      flash.now[:alert] = "Não encontramos este código no Open Food Facts. Preencha os dados do produto." if result.not_found?
      flash.now[:notice] = "Confira os dados antes de salvar." if result.found?
      render "products/new"
    end
  end
end

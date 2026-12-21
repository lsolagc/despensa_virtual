# A typed (or, later, scanned) Barcode goes to its Product's Restock when the
# Product is known; otherwise to the registration form, pre-filled from
# Open Food Facts when it knows the Barcode. Product Lookup decides which.
class ProductLookupsController < ApplicationController
  def show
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

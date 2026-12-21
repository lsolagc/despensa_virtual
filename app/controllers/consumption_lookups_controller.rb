# The way into a Consumption by scanning: a scanned or typed Barcode goes to
# its Product's Consumption form. Unlike a Restock, an unknown Barcode has
# nothing to consume, so it is not looked up in Open Food Facts.
class ConsumptionLookupsController < ApplicationController
  def show
    return if params[:barcode].blank?

    if (product = Product.find_by(barcode: params[:barcode]))
      redirect_to new_product_consumption_path(product)
    else
      flash.now[:alert] = "Nenhum produto cadastrado com este código de barras."
      render :show, status: :not_found
    end
  end
end

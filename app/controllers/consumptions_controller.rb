# Records that some Quantity of a Product was used. Pantry decides which
# Batches it comes from.
class ConsumptionsController < ApplicationController
  before_action :set_product

  def new
    @consumption = Consumption.new(product: @product)
  end

  def create
    @consumption = Pantry.consume(@product, quantity: params.expect(consumption: [ :quantity ])[:quantity])

    if @consumption.errors.none?
      redirect_to @product, notice: "Baixa registrada."
    else
      render :new, status: :unprocessable_content
    end
  end

  private
    def set_product
      @product = Product.find(params.expect(:product_id))
    end
end

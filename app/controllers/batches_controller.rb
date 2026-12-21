# A Batch is created by a Restock; editing or deleting it corrects or undoes
# that Restock. The stock rules live in Pantry.
class BatchesController < ApplicationController
  before_action :set_batch, only: %i[ edit update destroy ]

  def new
    @product = Product.find(params.expect(:product_id))
    @batch = @product.batches.new
  end

  def create
    @product = Product.find(params.expect(:product_id))
    @batch = Pantry.restock(@product, **restock_params)

    if @batch.persisted?
      redirect_to @product, notice: "Entrada registrada."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if Pantry.correct_restock(@batch, **restock_params).errors.none?
      redirect_to @batch.product, notice: "Entrada corrigida."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    Pantry.undo_restock(@batch)
    redirect_to @batch.product, notice: "Entrada desfeita.", status: :see_other
  end

  private
    def set_batch
      @batch = Batch.find(params.expect(:id))
    end

    def restock_params
      params.expect(batch: %i[ quantity expiry_date without_expiry_date ]).to_h.symbolize_keys
    end
end

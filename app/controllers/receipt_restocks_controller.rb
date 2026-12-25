# The user checks what goes to the Pantry, item by item, and confirms.
class ReceiptRestocksController < ApplicationController
  before_action :set_receipt

  def new
    @restock = ReceiptRestock.new(@receipt)
  end

  def create
    @restock = ReceiptRestock.new(@receipt, decisions)

    if @restock.save
      redirect_to @receipt, notice: t(".restocked")
    else
      flash.now[:alert] = t(".not_restocked")
      render :new, status: :unprocessable_content
    end
  end

  private
    def set_receipt
      @receipt = Receipt.find(params.expect(:receipt_id))
      redirect_to @receipt if @receipt.restocked? || !@receipt.detailed?
    end

    def decisions
      params.permit(lines: {}).to_h.fetch(:lines, {}) # by item id
    end
end

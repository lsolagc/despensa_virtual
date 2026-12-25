# Reads a Receipt from a picture and shows what was read, for the user to check.
# The picture is read and forgotten.
class ReceiptsController < ApplicationController
  before_action :set_receipt, only: %i[ show update ]

  def new
    set_latest
  end

  def create
    result = ReceiptReading.call(params.expect(:picture).path)
    return redirect_to result.receipt if result.read?

    @link = result.link
    refuse(result.outcome)
  rescue Vips::Error
    refuse(:not_a_picture)
  end

  def show
  end

  # Asks the tax office again for the Barcodes and discounts it didn't give.
  def update
    if ReceiptReading.add_details(@receipt)
      redirect_to @receipt, notice: t(".completed")
    else
      redirect_to @receipt, alert: t(".still_missing")
    end
  end

  private
    def set_receipt
      @receipt = Receipt.find(params.expect(:id))
    end

    def set_latest
      @latest = Receipt.latest_first.limit(20)
    end

    def refuse(reason)
      set_latest
      flash.now[:alert] = t(".#{reason}")
      render :new, status: :unprocessable_content
    end
end

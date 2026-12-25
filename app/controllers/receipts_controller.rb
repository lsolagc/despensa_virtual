# Reads a Receipt from a picture and shows what was read, for the user to check.
# The picture is read and forgotten.
class ReceiptsController < ApplicationController
  def new
  end

  def create
    result = ReceiptReading.call(params.expect(:picture).path)

    if result.read?
      redirect_to result.receipt
    else
      @link = result.link
      flash.now[:alert] = t(".#{result.outcome}")
      render :new, status: :unprocessable_content
    end
  rescue Vips::Error
    flash.now[:alert] = t(".not_a_picture")
    render :new, status: :unprocessable_content
  end

  def show
    @receipt = Receipt.find(params[:id])
  end
end

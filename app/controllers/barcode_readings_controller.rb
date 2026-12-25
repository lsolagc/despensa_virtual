# Reads the Barcode in a camera picture the browser could not read by itself.
# The picture is the request body; it is read and forgotten. The answer is JSON,
# with a null barcode when none stands out.
class BarcodeReadingsController < ApplicationController
  def create
    render json: { barcode: BlurredBarcode.read(request.body.read) }
  rescue Vips::Error
    head :unprocessable_content
  end
end

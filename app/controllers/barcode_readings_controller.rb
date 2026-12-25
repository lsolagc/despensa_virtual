# Reads the Barcode in a camera picture the browser could not read by itself.
# The picture is the request body; it is read and forgotten. The answer is JSON,
# with a null barcode when none stands out, and clear when it needs no second
# picture to confirm it.
class BarcodeReadingsController < ApplicationController
  def create
    reading = BlurredBarcode.read(request.body.read)
    render json: { barcode: reading&.barcode, clear: reading&.clear? || false }
  rescue Vips::Error
    head :unprocessable_content
  end
end

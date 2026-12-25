require "test_helper"

# Real pictures of a shiny pack held to a webcam, where the browser's reader
# finds nothing.
class BlurredBarcodeTest < ActiveSupport::TestCase
  test "reads a small Barcode on a curved pack with glare" do
    assert_equal "7892840822590", read("barcodes/shiny_pack_7892840822590.jpg")
  end

  test "reads a Barcode whose thin bars blur into each other" do
    assert_equal "7892840822590", read("barcodes/shiny_pack_blurred_7892840822590.jpg")
  end

  test "reads nothing rather than guess when glare hides half the bars" do
    assert_nil read("barcodes/shiny_pack_glare_7892840822590.jpg")
  end

  test "reads nothing in a picture without a Barcode" do
    assert_nil read("product.png")
  end

  test "a sharper picture is read clearly, a blurred one asks for confirmation" do
    assert_predicate BlurredBarcode.read(file_fixture("barcodes/shiny_pack_sharper_7892840822590.jpg").binread), :clear?
    assert_not_predicate BlurredBarcode.read(file_fixture("barcodes/shiny_pack_blurred_7892840822590.jpg").binread), :clear?
  end

  private
    def read(picture)
      BlurredBarcode.read(file_fixture(picture).binread)&.barcode
    end
end

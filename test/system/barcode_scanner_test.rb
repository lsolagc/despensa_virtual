require "application_system_test_case"

# The photos are decoded in the browser. Headless Chromium on Linux has no
# native Barcode Detection API, so these exercise the ZXing WebAssembly fallback.
class BarcodeScannerSystemTest < ApplicationSystemTestCase
  test "a photo of an EAN-13 is decoded and looked up like a typed Barcode" do
    stub_request(:get, %r{\Ahttps://world\.openfoodfacts\.org/api/v2/product/3017620422003})
      .to_return(body: file_fixture("open_food_facts/found.json").read, headers: { "Content-Type" => "application/json" })
    stub_request(:get, %r{\Ahttps://images\.openfoodfacts\.org/})
      .to_return(body: file_fixture("product.png").binread, headers: { "Content-Type" => "image/png" })

    visit root_url
    attach_file "Escolher foto do código", file_fixture("barcodes/ean13_3017620422003.jpg"), make_visible: true

    assert_text "Dados: Open Food Facts"
    assert_field "Nome", with: "Nutella"
    assert_field "Código de barras", with: "3017620422003"
  end

  test "a photo of an EAN-8 is decoded and looked up like a typed Barcode" do
    stub_request(:get, %r{\Ahttps://world\.openfoodfacts\.org/api/v2/product/78935761})
      .to_return(status: 404, body: file_fixture("open_food_facts/not_found.json").read)

    visit root_url
    attach_file "Escolher foto do código", file_fixture("barcodes/ean8_78935761.jpg"), make_visible: true

    assert_text "Não encontramos este código no Open Food Facts."
    assert_field "Código de barras", with: "78935761"
  end
end

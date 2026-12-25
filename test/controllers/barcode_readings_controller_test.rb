require "test_helper"

class BarcodeReadingsControllerTest < ActionDispatch::IntegrationTest
  test "answers with the Barcode in the picture" do
    post barcode_reading_url, params: file_fixture("barcodes/shiny_pack_7892840822590.jpg").binread, headers: { "Content-Type" => "image/jpeg" }

    assert_equal({ "barcode" => "7892840822590", "clear" => false }, response.parsed_body)
  end

  test "answers with no Barcode when none stands out" do
    post barcode_reading_url, params: file_fixture("product.png").binread, headers: { "Content-Type" => "image/png" }

    assert_equal({ "barcode" => nil, "clear" => false }, response.parsed_body)
  end

  test "refuses what is not a picture" do
    post barcode_reading_url, params: "not a picture", headers: { "Content-Type" => "image/jpeg" }

    assert_response :unprocessable_content
  end
end

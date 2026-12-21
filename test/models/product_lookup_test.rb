require "test_helper"

# Product Lookup is the only place the suite mocks HTTP. Open Food Facts
# answers come from test/fixtures/files/open_food_facts (see its README).
class ProductLookupTest < ActiveSupport::TestCase
  PRODUCT_URL = %r{\Ahttps://world\.openfoodfacts\.org/api/v2/product/}
  NUTELLA_PICTURE = "https://images.openfoodfacts.org/images/products/301/762/042/2003/front_en.399.400.jpg"

  test "a known Barcode returns its Product without asking Open Food Facts" do
    product = Product.create!(name: "Arroz Tio João 1 kg", barcode: "7893500018469")

    result = ProductLookup.call("7893500018469")

    assert result.known?
    assert_equal product, result.product
  end

  test "an unknown Barcode found in Open Food Facts returns its details in Portuguese, ready for review" do
    answer_with "found_in_portuguese.json"

    result = ProductLookup.call("7893500018469")

    assert result.found?
    assert result.product.new_record?
    assert_equal "Arroz Tipo 1 Tio João", result.product.name
    assert_equal "Tio João", result.product.brand
    assert_equal "1 kg", result.product.package_size
    assert_equal "7893500018469", result.product.barcode
    assert result.product.from_open_food_facts?
  end

  test "without a Portuguese name the Product gets the name Open Food Facts shows first" do
    answer_with "found.json"

    result = ProductLookup.call("3017620422003")

    assert result.found?
    assert_equal "Nutella", result.product.name
    assert_equal "Ferrero", result.product.brand
    assert_equal "400g", result.product.package_size
  end

  test "the looked-up picture is downloaded and stored locally" do
    answer_with "found.json"

    picture = ProductLookup.call("3017620422003").product.picture

    assert picture.attached?
    assert_equal "image/png", picture.content_type
    assert_equal file_fixture("product.png").binread, picture.download
    assert_requested :get, NUTELLA_PICTURE
  end

  test "fields Open Food Facts lacks are left blank for the user to fill in" do
    answer_with "missing_fields.json"

    product = ProductLookup.call("200000000034").product

    assert_equal "Some product", product.name
    assert_nil product.brand
    assert_equal "100 g", product.package_size
    assert_not product.picture.attached?
    assert_not_requested :get, %r{\Ahttps://images\.openfoodfacts\.org/}
  end

  test "a Barcode Open Food Facts doesn't know leads to Manual Registration" do
    answer_with "not_found.json", status: 404

    result = ProductLookup.call("12345678")

    assert result.not_found?
    assert_manual_registration_for "12345678", result.product
  end

  test "when Open Food Facts takes too long the lookup falls back to Manual Registration" do
    stub_request(:get, PRODUCT_URL).to_timeout

    result = ProductLookup.call("7893500018469")

    assert result.not_found?
    assert_manual_registration_for "7893500018469", result.product
  end

  test "when Open Food Facts is down the lookup falls back to Manual Registration" do
    stub_request(:get, PRODUCT_URL).to_return(status: 503, body: "<html>Service Unavailable</html>")

    assert ProductLookup.call("7893500018469").not_found?
  end

  test "a picture that can't be downloaded still leaves the details for review" do
    answer_with "found.json"
    stub_request(:get, NUTELLA_PICTURE).to_timeout

    result = ProductLookup.call("3017620422003")

    assert result.found?
    assert_equal "Nutella", result.product.name
    assert_not result.product.picture.attached?
  end

  test "Open Food Facts is asked only for the fields Product Lookup uses, by an app that names itself" do
    answer_with "found.json"

    ProductLookup.call("3017620422003")

    assert_requested :get, "https://world.openfoodfacts.org/api/v2/product/3017620422003",
      query: { "fields" => "product_name,product_name_pt,brands,quantity,image_front_url" },
      headers: { "User-Agent" => %r{\ADespensaVirtual/\S+ \(https://github\.com/lsolagc/despensa_virtual\)\z} }
  end

  test "something that isn't a Barcode is never sent to Open Food Facts" do
    result = ProductLookup.call("../search?q=1")

    assert result.not_found?
    assert_not_requested :get, PRODUCT_URL
  end

  test "an empty Barcode finds no Product, not even one without a Barcode" do
    Product.create!(name: "Banana prata")

    result = ProductLookup.call("  ")

    assert result.not_found?
    assert result.product.new_record?
  end

  test "spaces typed in a Barcode are ignored" do
    product = Product.create!(name: "Arroz Tio João 1 kg", barcode: "7893500018469")

    assert_equal product, ProductLookup.call(" 789 3500 018469 ").product
  end

  private
    def assert_manual_registration_for(barcode, product)
      assert product.new_record?
      assert_equal barcode, product.barcode
      assert_nil product.name
      assert product.from_manual?
    end

    def answer_with(fixture, status: 200)
      stub_request(:get, PRODUCT_URL).with(query: hash_including({}))
        .to_return(status: status, body: file_fixture("open_food_facts/#{fixture}").read,
          headers: { "Content-Type" => "application/json" })
      stub_request(:get, %r{\Ahttps://images\.openfoodfacts\.org/})
        .to_return(body: file_fixture("product.png").binread, headers: { "Content-Type" => "image/png" })
    end
end

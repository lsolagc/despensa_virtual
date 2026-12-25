require "test_helper"

class ProductDetailsJobTest < ActiveJob::TestCase
  setup do
    @product = Product.create!(name: "ARROZ T JOAO T1 5KG", barcode: "7893500018469")
  end

  test "completes a Product with what Open Food Facts knows" do
    answer_with "found_in_portuguese.json"

    ProductDetailsJob.perform_now(@product, "ARROZ T JOAO T1 5KG")

    assert_equal [ "Arroz Tipo 1 Tio João", "Tio João" ], [ @product.reload.name, @product.brand ]
    assert @product.from_open_food_facts?
  end

  test "leaves the Product as it is when Open Food Facts doesn't know it" do
    answer_with "not_found.json", status: 404

    ProductDetailsJob.perform_now(@product, "ARROZ T JOAO T1 5KG")

    assert_equal "ARROZ T JOAO T1 5KG", @product.reload.name
    assert @product.from_manual?
  end

  test "leaves alone a name the user changed" do
    @product.update!(name: "Arroz do dia a dia")

    ProductDetailsJob.perform_now(@product, "ARROZ T JOAO T1 5KG")

    assert_equal "Arroz do dia a dia", @product.reload.name
  end

  test "asks about one Product at a time, within what Open Food Facts allows" do
    others = [ @product, Product.create!(name: "Banana"), Product.create!(name: "Tang", barcode: "7622210571687") ]

    freeze_time do
      ProductDetailsJob.enqueue_for(others)
      assert_equal [ 0, 6 ], enqueued_jobs.map { |job| (Time.at(job[:at] || Time.current) - Time.current).round }
    end
  end

  private
    def answer_with(fixture, status: 200)
      stub_request(:get, %r{\Ahttps://world\.openfoodfacts\.org/api/v2/product/7893500018469})
        .to_return(status: status, body: file_fixture("open_food_facts/#{fixture}").read)
      stub_request(:get, %r{\Ahttps://images\.openfoodfacts\.org/}).to_return(status: 404)
    end
end

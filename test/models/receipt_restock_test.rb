require "test_helper"

class ReceiptRestockTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  KEY = "35261212345678000195650010000123451123456785"
  TANG = { name: "SUCO PO TANG LARANJA 18G", code: "9001", barcode: "7622210571687", quantity: 12, unit: "UN", unit_price: 1.19, total_price: 14.28 }.freeze
  BANANA = { name: "BANANA PRATA KG", code: "2004", quantity: 0.435, unit: "KG", unit_price: 6.99, total_price: 3.04 }.freeze

  test "twelve packs on the Receipt are twelve in the Pantry, without scanning any" do
    tang = Product.create!(name: "Tang laranja", barcode: "7622210571687")

    assert restock(receipt(TANG))

    assert_equal 12, Pantry.stock_of(tang)
    assert_equal 1, StockMovement.restock.count
  end

  test "a new Product is registered, and completed later from Open Food Facts" do
    receipt = receipt(TANG)

    assert_enqueued_jobs(1, only: ProductDetailsJob) { assert restock(receipt) }

    product = Product.find_by!(barcode: "7622210571687")
    assert_equal "SUCO PO TANG LARANJA 18G", product.name
    assert_equal product, receipt.items.first.reload.product
  end

  test "what was weighed counts as one, and is recognised in the next Receipt of the chain" do
    restock(receipt(BANANA))
    banana = Product.find_by!(name: "BANANA PRATA KG")
    assert_equal 1, Pantry.stock_of(banana)

    other_store = KEY.sub("0001", "0002")
    assert_no_difference("Product.count") { restock(receipt(BANANA, access_key: other_store)) }
    assert_equal 2, Pantry.stock_of(banana)

    other_chain = KEY.sub("12345678", "87654321")
    assert_difference("Product.count", 1) { restock(receipt(BANANA, access_key: other_chain)) }
  end

  test "the user chooses the items, the quantities and the Expiry Dates" do
    receipt = receipt(TANG, BANANA)
    tang, banana = receipt.items.to_a

    assert restock(receipt, tang.id.to_s => { "chosen" => "1", "quantity" => "10", "expiry_date" => "2027-06-30" },
      banana.id.to_s => { "chosen" => "0", "quantity" => "1" })

    batch = Batch.sole
    assert_equal [ 10, Date.new(2027, 6, 30) ], [ batch.quantity, batch.expiry_date ]
  end

  test "a Receipt goes to the Pantry only once" do
    receipt = receipt(TANG)
    assert restock(receipt)

    assert_no_difference("Batch.count") { assert_not restock(Receipt.find(receipt.id)) }
  end

  test "nothing changes when a quantity makes no sense or nothing was chosen" do
    receipt = receipt(TANG, BANANA)
    tang, banana = receipt.items.map { |item| item.id.to_s }

    assert_no_difference([ "Batch.count", "Product.count" ]) do
      assert_not restock(receipt, tang => { "chosen" => "1", "quantity" => "2" }, banana => { "chosen" => "1", "quantity" => "0" })
      assert_not restock(receipt, tang => { "chosen" => "0" })
    end
    assert_not receipt.reload.restocked?
  end

  test "the prices of a Product are what was paid for each, latest first" do
    receipt(TANG, issued_at: 1.month.ago)
    receipt(TANG.merge(unit_price: 1.49, total_price: 17.88, discount: 1.20), access_key: KEY.sub("0001", "0002"), issued_at: 1.day.ago)
    tang = Product.create!(name: "Tang laranja", barcode: "7622210571687")

    assert_equal [ BigDecimal("1.39"), BigDecimal("1.19") ], ReceiptItem.prices_of(tang).map { |item| item.paid_each.round(2) }
  end

  private
    def receipt(*items, access_key: KEY, issued_at: Time.current)
      Receipt.create!(access_key:, issued_at:, detailed: true, items: items.map { |item| ReceiptItem.new(item) })
    end

    def restock(receipt, decisions = nil)
      ReceiptRestock.new(receipt, decisions).save
    end
end

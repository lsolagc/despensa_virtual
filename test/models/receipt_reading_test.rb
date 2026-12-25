require "test_helper"
require "receipt_test_helper"

class ReceiptReadingTest < ActiveSupport::TestCase
  include ReceiptTestHelper

  test "a photo of a Receipt on bent paper becomes a saved Receipt with its items" do
    stub_tax_office

    result = read_receipt

    assert result.read?
    receipt = result.receipt.reload
    assert receipt.detailed?
    assert_equal ACCESS_KEY, receipt.access_key
    assert_equal "SUPERMERCADO EXEMPLO LTDA", receipt.store_name
    assert_equal Time.zone.local(2026, 12, 24, 18, 32, 10), receipt.issued_at
    assert_equal BigDecimal("1040"), receipt.total
    assert_equal [ "SUCO PO TANG LARANJA 18G", "BANANA PRATA KG", "ARROZ TIO JOÃO T1 5KG" ], receipt.items.map(&:name)
    assert_equal [ "7622210571687", nil, "7893500018469" ], receipt.items.map(&:barcode)
    assert_equal [ BigDecimal("0.435"), "KG", BigDecimal("6.99"), BigDecimal("3.04"), "2004" ],
      receipt.items.second.then { |item| [ item.quantity, item.unit, item.unit_price, item.total_price, item.code ] }
  end

  test "a product that went through the till twice is one item" do
    stub_tax_office

    tang = read_receipt.receipt.items.first

    assert_equal [ 12, BigDecimal("1.19"), BigDecimal("14.28") ], [ tang.quantity, tang.unit_price, tang.total_price ]
  end

  test "each item has its discount, and they add up to what was paid" do
    stub_tax_office

    receipt = read_receipt.receipt

    assert_equal [ 0, 0, BigDecimal("7.22") ], receipt.items.map(&:discount)
    assert_equal BigDecimal("1022.68"), receipt.items.last.paid
    assert_equal 0, receipt.difference
  end

  test "the detailed page is asked for as the site's button does" do
    stub_tax_office
    read_receipt

    assert_requested :post, BUTTON, headers: { "Cookie" => "session=1" },
      body: { "__EVENTTARGET" => "btnVisualizarAbas", "__VIEWSTATE" => "abc+/=" }
  end

  test "a connection dropped once is tried again" do
    stub_tax_office
    stub_request(:get, DETAILS).to_raise(EOFError).then.to_return(**receipt_page("detailed_page.html"))

    assert read_receipt.receipt.detailed?
  end

  test "without the detailed page the Receipt is saved with less, and completed later" do
    stub_tax_office details: nil

    receipt = read_receipt.receipt
    assert_not receipt.detailed?
    assert_equal [ "SUCO PO TANG LARANJA 18G", "BANANA PRATA KG", "ARROZ TIO JOÃO T1 5KG" ], receipt.items.map(&:name)
    assert_equal BigDecimal("-7.22"), receipt.difference
    assert_not ReceiptReading.add_details(receipt)

    stub_tax_office
    assert ReceiptReading.add_details(receipt)
    assert_equal [ "7622210571687", nil, "7893500018469" ], receipt.reload.items.map(&:barcode)
  end

  test "a Receipt saved before the app read details gets them when read again" do
    stub_tax_office
    old = Receipt.create!(access_key: ACCESS_KEY, items: [ ReceiptItem.new(name: "BANANA", quantity: 1, unit_price: 1, total_price: 1) ])

    assert_equal old, read_receipt.receipt
    assert old.reload.detailed?
    assert_equal 3, old.items.count
  end

  test "reading a Receipt doesn't change the Pantry" do
    stub_tax_office

    assert_no_difference([ "Product.count", "Batch.count", "StockMovement.count" ]) { read_receipt }
  end

  test "a Receipt read again is the saved one, without asking the tax office" do
    stub_tax_office
    first = read_receipt.receipt

    assert_equal first, read_receipt.receipt
    assert_requested :get, ADDRESS, times: 1
  end

  test "a photo without a QR code reads nothing" do
    assert_equal :no_qr_code, ReceiptReading.call(file_fixture("product.png").to_s).outcome
  end

  test "when the site doesn't answer nothing is saved, and the address is kept for the user" do
    stub_request(:get, ADDRESS).to_timeout

    result = read_receipt

    assert_equal :unavailable, result.outcome
    assert_equal ADDRESS, result.link.uri.to_s
    assert_equal 0, Receipt.count
  end

  test "when the site asks for a captcha nothing is saved" do
    stub_tax_office page: "captcha.html"

    assert_equal :not_understood, read_receipt.outcome
    assert_equal 0, Receipt.count
  end

  test "a page with a row that isn't understood has no items, rather than some" do
    assert_empty Receipt::Page.new(file_fixture("receipts/page.html").read.sub("Rqtd", "changed")).items
    assert_empty Receipt::DetailedPage.new(file_fixture("receipts/detailed_page.html").read.sub("fixo-prod-serv-qtd", "changed")).items
  end

  test "redirects are followed inside government sites only" do
    stub_request(:get, ADDRESS).to_return(status: 302, headers: { "Location" => "/moved?p=#{ACCESS_KEY}|3|1" })
    stub_request(:get, "https://www.nfce.fazenda.sp.gov.br/moved?p=#{ACCESS_KEY}%7C3%7C1")
      .to_return(status: 302, headers: { "Location" => "https://example.com/" })

    assert_equal :unavailable, read_receipt.outcome
    assert_not_requested :get, "https://example.com/"
  end
end

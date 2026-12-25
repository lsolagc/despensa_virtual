require "test_helper"

class ReceiptReadingTest < ActiveSupport::TestCase
  ACCESS_KEY = "35261212345678000195650010000123451123456785"
  SITE = "https://www.nfce.fazenda.sp.gov.br/NFCeConsultaPublica/Paginas/ConsultaQRCode.aspx"
  ADDRESS = "#{SITE}?p=#{ACCESS_KEY}%7C3%7C1"

  test "a photo of a Receipt on bent paper becomes a saved Receipt with its items" do
    answer_with "page.html"

    result = read_photo

    assert result.read?
    receipt = result.receipt.reload
    assert_equal ACCESS_KEY, receipt.access_key
    assert_equal "SUPERMERCADO EXEMPLO LTDA", receipt.store_name
    assert_equal Time.zone.local(2026, 12, 24, 18, 32, 10), receipt.issued_at
    assert_equal BigDecimal("1040"), receipt.total
    assert_equal [ "SUCO PO TANG LARANJA 18G", "BANANA PRATA KG", "ARROZ TIO JOÃO T1 5KG" ], receipt.items.map(&:name)
    assert_equal [ BigDecimal("0.435"), "KG", BigDecimal("6.99"), BigDecimal("3.04"), "2004" ],
      receipt.items.second.then { |item| [ item.quantity, item.unit, item.unit_price, item.total_price, item.code ] }
    assert_equal BigDecimal("1029.90"), receipt.items.third.total_price
  end

  test "a product that went through the till twice is one item" do
    answer_with "page.html"

    tang = read_photo.receipt.items.first

    assert_equal [ 12, BigDecimal("1.19"), BigDecimal("14.28") ], [ tang.quantity, tang.unit_price, tang.total_price ]
  end

  test "the discount is what the items add up to over what was paid" do
    answer_with "page.html"

    assert_equal BigDecimal("-7.22"), read_photo.receipt.difference
  end

  test "reading a Receipt doesn't change the Pantry" do
    answer_with "page.html"

    assert_no_difference([ "Product.count", "Batch.count", "StockMovement.count" ]) { read_photo }
  end

  test "a Receipt read again is the saved one, without asking the tax office" do
    answer_with "page.html"
    first = read_photo.receipt

    assert_equal first, read_photo.receipt
    assert_requested :get, ADDRESS, times: 1
  end

  test "a photo without a QR code reads nothing" do
    assert_equal :no_qr_code, ReceiptReading.call(file_fixture("product.png").to_s).outcome
  end

  test "when the site doesn't answer nothing is saved, and the address is kept for the user" do
    stub_request(:get, ADDRESS).to_timeout

    result = read_photo

    assert_equal :unavailable, result.outcome
    assert_equal ADDRESS, result.link.uri.to_s
    assert_equal 0, Receipt.count
  end

  test "when the site asks for a captcha nothing is saved" do
    answer_with "captcha.html"

    assert_equal :not_understood, read_photo.outcome
    assert_equal 0, Receipt.count
  end

  test "a page with a row that isn't understood has no items, rather than some" do
    html = file_fixture("receipts/page.html").read.sub("Rqtd", "changed")

    assert_empty Receipt::Page.new(html).items
  end

  test "redirects are followed inside government sites only" do
    stub_request(:get, ADDRESS).to_return(status: 302, headers: { "Location" => "/moved?p=#{ACCESS_KEY}|3|1" })
    stub_request(:get, "https://www.nfce.fazenda.sp.gov.br/moved?p=#{ACCESS_KEY}%7C3%7C1")
      .to_return(status: 302, headers: { "Location" => "https://example.com/" })

    assert_equal :unavailable, read_photo.outcome
    assert_not_requested :get, "https://example.com/"
  end

  private
    def read_photo
      ReceiptReading.call(file_fixture("receipts/bent.jpg").to_s)
    end

    def answer_with(page)
      stub_request(:get, ADDRESS).to_return(body: file_fixture("receipts/#{page}").read, headers: { "Content-Type" => "text/html; charset=utf-8" })
    end
end

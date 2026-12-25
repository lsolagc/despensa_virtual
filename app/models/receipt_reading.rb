# Turns a picture of a Receipt into a saved Receipt: reads its QR code, asks the
# tax office about it and saves what the page says.
module ReceiptReading
  extend self

  # outcome: read, no_qr_code, unavailable (the site didn't answer) or
  # not_understood (it answered something else, such as a captcha).
  # link: what the QR code said, when it was read.
  Result = Data.define(:outcome, :receipt, :link) do
    def initialize(outcome:, receipt: nil, link: nil) = super
    def read? = outcome == :read
  end

  # picture: the path of an image file.
  def call(picture)
    link = Receipt::Link.parse(Receipt::QrCode.read(picture))
    return Result.new(outcome: :no_qr_code) if link.nil?

    receipt = Receipt.find_by(access_key: link.access_key)
    return Result.new(outcome: :read, receipt:, link:) if receipt

    html = Receipt::TaxOffice.fetch(link)
    return Result.new(outcome: :unavailable, link:) if html.nil?

    receipt = receipt_from(Receipt::Page.new(html), link)
    receipt.save ? Result.new(outcome: :read, receipt:, link:) : Result.new(outcome: :not_understood, link:)
  end

  private
    def receipt_from(page, link)
      Receipt.new(access_key: link.access_key, store_name: page.store_name, issued_at: page.issued_at, total: page.total) do |receipt|
        receipt.items.build(page.items)
      end
    end
end

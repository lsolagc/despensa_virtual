# Turns a picture of a Receipt into a saved Receipt: reads its QR code, asks the
# tax office about it and saves what the pages say.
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
    if receipt
      add_details(receipt, link)
      Result.new(outcome: :read, receipt:, link:)
    else
      ask_about(link)
    end
  end

  # The detailed page fails now and then, and the Receipt is saved without it.
  # This asks for it again. Returns whether the Receipt has its details now.
  def add_details(receipt, link = Receipt::Link.parse(receipt.address))
    return receipt.detailed? if receipt.detailed? || receipt.restocked? || link.nil?

    items = detailed_items(Receipt::TaxOffice.new(link))
    return false if items.empty?

    receipt.transaction do
      receipt.items.destroy_all
      receipt.items.build(items)
      receipt.update!(address: link.uri.to_s, detailed: true)
    end
    true
  end

  private
    def ask_about(link)
      tax_office = Receipt::TaxOffice.new(link)
      return Result.new(outcome: :unavailable, link:) if tax_office.summary.nil?

      page = Receipt::Page.new(tax_office.summary)
      details = page.items.any? ? detailed_items(tax_office) : []
      receipt = Receipt.new(access_key: link.access_key, address: link.uri.to_s, store_name: page.store_name,
        issued_at: page.issued_at, total: page.total, detailed: details.any?)
      receipt.items.build(details.presence || page.items)
      receipt.save ? Result.new(outcome: :read, receipt:, link:) : Result.new(outcome: :not_understood, link:)
    end

    def detailed_items(tax_office)
      html = tax_office.details
      html ? Receipt::DetailedPage.new(html).items : []
    end
end

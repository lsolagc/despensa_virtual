# Understands the page most states show for a Receipt (checked with one from
# São Paulo; other states are said to share the layout). It is not an API and can change without
# notice, so a page that looks different has no items, instead of wrong ones.
class Receipt::Page
  def initialize(html)
    @page = Nokogiri::HTML5(html)
  end

  def store_name
    text(@page.at_css(".txtTopo"))
  end

  def issued_at
    if (found = @page.text.match(%r{Emissão:\s*(\d{2}/\d{2}/\d{4}\s+\d{2}:\d{2}(?::\d{2})?)}))
      Time.zone.parse(found[1])
    end
  end

  def total
    labelled_total("Valor a pagar") || labelled_total("Valor total")
  end

  # Attributes for ReceiptItems, or an empty list unless every row is understood.
  # The page has a row each time a product went through the till; here all the
  # rows of a product with the same price are one item, as on paper.
  def items
    rows = @page.css("#tabResult tr").map { |row| item(row) }
    return [] unless rows.all? { |row| row.values_at(:name, :quantity, :unit_price, :total_price).all? }

    rows.group_by { |row| row.except(:quantity, :total_price) }.map do |product, same|
      product.merge(quantity: same.sum { |row| row[:quantity] }, total_price: same.sum { |row| row[:total_price] })
    end
  end

  private
    def item(row)
      {
        name: text(row.at_css(".txtTit, .txtTit2")),
        code: text(row.at_css(".RCod"))&.slice(/\d+/),
        quantity: number(row.at_css(".Rqtd")),
        unit: text(row.at_css(".RUN"))&.split(":")&.last&.strip,
        unit_price: number(row.at_css(".RvlUnit")),
        total_price: number(row.at_css(".valor"))
      }
    end

    def labelled_total(label)
      row = @page.css("#totalNota label").find { |element| text(element).start_with?(label) }
      number(row&.parent&.at_css(".totalNumb"))
    end

    # "Vl. Unit.: 1.234,56" is 1234.56
    def number(element)
      digits = text(element)&.slice(/\d[\d.]*(,\d+)?\z/)
      digits && BigDecimal(digits.delete(".").tr(",", "."))
    end

    def text(element)
      element&.text&.gsub(/[[:space:]]+/, " ")&.strip.presence
    end
end

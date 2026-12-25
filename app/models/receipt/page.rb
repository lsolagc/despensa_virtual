# Understands the page a Receipt's QR code leads to (checked with one from São
# Paulo; other states are said to share the layout). It is not an API and can
# change without notice, so a page that looks different has no items, instead of
# wrong ones.
class Receipt::Page
  include Receipt::Rows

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

  private
    def rows
      @page.css("#tabResult tr").map do |row|
        {
          name: text(row.at_css(".txtTit, .txtTit2")),
          code: text(row.at_css(".RCod"))&.slice(/\d+/),
          quantity: number(row.at_css(".Rqtd")),
          unit: text(row.at_css(".RUN"))&.split(":")&.last&.strip,
          unit_price: number(row.at_css(".RvlUnit")),
          total_price: number(row.at_css(".valor"))
        }
      end
    end

    def labelled_total(label)
      row = @page.css("#totalNota label").find { |element| text(element).start_with?(label) }
      number(row&.parent&.at_css(".totalNumb"))
    end
end

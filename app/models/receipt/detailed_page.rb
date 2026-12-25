# Understands the page with everything about a Receipt, which has the Barcode and
# the discount of each item (checked with one from São Paulo). As in
# Receipt::Page, a page that looks different has no items.
class Receipt::DetailedPage
  include Receipt::Rows

  BARCODE = /\A(?!0+\z)\d{8,14}\z/ # "SEM GTIN" when there is none

  def initialize(html)
    @page = Nokogiri::HTML5(html)
  end

  private
    # A table with the name and the total of each item, and after it one with the rest.
    def rows
      @page.css("#Prod table.toggle").map do |heading|
        fields = fields(heading.next_element)
        {
          name: text(heading.at_css(".fixo-prod-serv-descricao")),
          code: text(fields["Código do Produto"]),
          barcode: text(fields["Código EAN Comercial"])&.slice(BARCODE),
          quantity: number(heading.at_css(".fixo-prod-serv-qtd")),
          unit: text(heading.at_css(".fixo-prod-serv-uc")),
          unit_price: number(fields["Valor unitário de comercialização"])&.round(4),
          total_price: number(heading.at_css(".fixo-prod-serv-vb")),
          discount: number(fields["Valor do Desconto"]) || 0
        }
      end
    end

    def fields(table)
      return {} if table.nil?

      table.css("label").to_h { |label| [ text(label), label.next_element ] }
    end
end

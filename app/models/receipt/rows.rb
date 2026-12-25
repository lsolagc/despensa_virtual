# What the tax office's two pages about a Receipt have in common: rows of
# products, texts and Brazilian numbers. Including classes define #rows, with the
# attributes of a ReceiptItem for each row of the page.
module Receipt::Rows
  AMOUNTS = %i[ quantity total_price discount ].freeze
  REQUIRED = %i[ name quantity unit_price total_price ].freeze

  # Attributes for ReceiptItems, or an empty list unless every row is understood.
  # The pages have a row each time a product went through the till; here all the
  # rows of a product with the same price are one item, as on paper.
  def items
    all = rows
    return [] unless all.all? { |row| row.values_at(*REQUIRED).all? }

    all.group_by { |row| row.except(*AMOUNTS) }.map do |product, same|
      product.merge((AMOUNTS & same.first.keys).index_with { |amount| same.sum { |row| row[amount] } })
    end
  end

  private
    # "Vl. Unit.: 1.234,56" is 1234.56
    def number(element)
      digits = text(element)&.slice(/\d[\d.]*(,\d+)?\z/)
      digits && BigDecimal(digits.delete(".").tr(",", "."))
    end

    def text(element)
      element&.text&.gsub(/[[:space:]]+/, " ")&.strip.presence
    end
end

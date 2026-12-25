# Finds out what Product a Barcode belongs to: one already in the Pantry, or
# one described by Open Food Facts, or none (see the v1 spec, issue #2).
#
# The answer always carries a Product: the saved one when the Barcode is
# known, otherwise a new one holding what was found, for the user to review
# and save. Each Product is looked up once; later lookups find it saved.
module ProductLookup
  extend self

  Result = Data.define(:outcome, :product) do
    def known? = outcome == :known
    def found? = outcome == :found
    def not_found? = outcome == :not_found
  end

  def call(barcode)
    barcode = Product.normalize_value_for(:barcode, barcode.to_s)
    return not_found(barcode) unless Product.barcode?(barcode)

    if (product = Product.find_by(barcode: barcode))
      Result.new(outcome: :known, product: product)
    elsif (details = OpenFoodFacts.fetch(barcode))
      Result.new(outcome: :found, product: product_from(barcode, details))
    else
      not_found(barcode)
    end
  end

  # Replaces what a saved Product is called, and adds the rest, when Open Food
  # Facts knows its Barcode.
  def complete(product)
    details = OpenFoodFacts.fetch(product.barcode)
    product.update(attributes_from(details).compact_blank) if details
  end

  private
    def not_found(barcode)
      Result.new(outcome: :not_found, product: Product.new(barcode: barcode))
    end

    def product_from(barcode, details)
      Product.new(barcode: barcode, **attributes_from(details))
    end

    def attributes_from(details)
      {
        name: details["product_name_pt"].presence || details["product_name"],
        brand: details["brands"],
        package_size: details["quantity"],
        source: :open_food_facts,
        picture: OpenFoodFacts.download_picture(details["image_front_url"])
      }
    end
end

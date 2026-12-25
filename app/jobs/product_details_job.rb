# Completes a Product registered from a Receipt, where names are short and there
# is no picture, with what Open Food Facts knows about it.
class ProductDetailsJob < ApplicationJob
  # Open Food Facts limits how many Products an app may ask about per minute.
  INTERVAL = 6.seconds

  def self.enqueue_for(products)
    products.select(&:barcode).each_with_index do |product, place|
      set(wait: INTERVAL * place).perform_later(product, product.name)
    end
  end

  # name: the one the Product had, to leave alone what the user changed meanwhile.
  def perform(product, name)
    ProductLookup.complete(product) if product.from_manual? && product.name == name
  end
end

# What the user asked to take out of the Pantry: some Quantity of one
# Product. Pantry.consume decides which Batches it comes from.
class Consumption
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :product
  attribute :quantity, :decimal, default: 1

  validates :quantity, numericality: { greater_than: 0 }
  validate :quantity_within_stock

  def stock
    @stock ||= Pantry.stock_of(product)
  end

  private
    # The Pantry never goes below zero.
    def quantity_within_stock
      if quantity.to_d > stock
        errors.add(:quantity, :greater_than_stock, stock: Product.quantity_with_unit(stock, product.unit))
      end
    end
end

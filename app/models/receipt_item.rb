# One line of a Receipt, in the store's own words. product: what it was in the
# Pantry, once restocked.
class ReceiptItem < ApplicationRecord
  WEIGHED = /\A(kg|g|l|ml)\z/i

  belongs_to :receipt
  belongs_to :product, optional: true

  validates :name, presence: true
  validates :quantity, :unit_price, :total_price, :discount, numericality: true

  # Every time a Product was on a Receipt, latest first: its price history.
  def self.prices_of(product)
    bought = where(product: product)
    bought = bought.or(where(barcode: product.barcode)) if product.barcode
    bought.joins(:receipt).includes(:receipt).merge(Receipt.latest_first)
  end

  def paid = total_price - discount

  # What each one, or each kilo, cost in the end.
  def paid_each = quantity.zero? ? unit_price : paid / quantity

  def weighed? = unit.to_s.match?(WEIGHED) || quantity != quantity.to_i

  # The Product this is, or nil when the Pantry doesn't have it yet. Without a
  # Barcode (fruit, bread) it is what the same code of the same chain was before.
  def known_product
    product || (barcode ? Product.find_by(barcode: barcode) : same_code_before&.product)
  end

  private
    def same_code_before
      return if code.blank?

      self.class.where(code: code, barcode: nil).where.not(product: nil).joins(:receipt)
        .where("substr(receipts.access_key, 7, 8) = ?", receipt.chain).order(id: :desc).first
    end
end

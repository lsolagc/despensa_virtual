# One line of a Receipt, in the store's own words.
class ReceiptItem < ApplicationRecord
  belongs_to :receipt

  validates :name, presence: true
  validates :quantity, :unit_price, :total_price, numericality: true
end

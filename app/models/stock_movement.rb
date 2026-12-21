# History of every Restock, Consumption and discard. No v1 screen reads it;
# it is kept from day one for consumption forecasting (spec, issue #2).
class StockMovement < ApplicationRecord
  belongs_to :product
  belongs_to :batch, optional: true

  enum :kind, { restock: "restock", consumption: "consumption", discard: "discard" }, validate: true

  validates :quantity, numericality: { greater_than: 0 }
end

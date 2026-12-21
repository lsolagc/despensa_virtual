# An entry on the Shopping List: a Suggested Item the Pantry added because
# its Product is Running Low, or a Manual Item for a Product or free text.
class ShoppingListItem < ApplicationRecord
  belongs_to :product, optional: true

  normalizes :name, with: ->(value) { value.squish.presence }

  validates :name, presence: true, unless: :product
  validates :product, uniqueness: { conditions: -> { pending } }, allow_nil: true, unless: :bought?

  scope :suggested, -> { where(suggested: true) }
  scope :pending, -> { where(bought_at: nil) }
  scope :bought, -> { where.not(bought_at: nil) }

  # What to buy: the Product's name, or the free text of a Manual Item.
  def name
    product&.name || super
  end

  def bought?
    bought_at.present?
  end
end

# A supermarket's receipt (NFC-e), as published by the state's tax office. Each
# one is saved once, by its Access Key, however many times it is read. Saving it
# doesn't change the Pantry.
class Receipt < ApplicationRecord
  has_many :items, -> { order(:id) }, class_name: "ReceiptItem", dependent: :destroy, inverse_of: :receipt

  validates :access_key, presence: true, uniqueness: true
  validates :items, presence: true

  def items_total
    items.sum(&:total_price)
  end

  # What was paid for the Receipt minus what its items add up to: negative with
  # a discount. When it is not zero the user should look closer.
  def difference
    total ? total - items_total : 0
  end
end

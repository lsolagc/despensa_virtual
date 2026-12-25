# A supermarket's receipt (NFC-e), as published by the state's tax office. Each
# one is saved once, by its Access Key, however many times it is read. Reading
# it doesn't change the Pantry; a ReceiptRestock does, once.
class Receipt < ApplicationRecord
  # detailed: whether its items came with Barcodes and discounts.
  # address: where the tax office shows it, to ask for the details again.
  has_many :items, -> { order(:id) }, class_name: "ReceiptItem", dependent: :destroy, inverse_of: :receipt

  validates :access_key, presence: true, uniqueness: true
  validates :items, presence: true

  scope :latest_first, -> { order(issued_at: :desc, id: :desc) }

  # The first half of the CNPJ, the same in all the stores of a chain. The
  # Access Key carries it.
  def chain = access_key[6, 8]

  def items_total
    items.sum(&:paid)
  end

  # What was paid for the Receipt minus what its items add up to: negative with
  # a discount that no item shows. When it is not zero the user should look closer.
  def difference
    total ? total - items_total : 0
  end

  def restocked? = restocked_at.present?
end

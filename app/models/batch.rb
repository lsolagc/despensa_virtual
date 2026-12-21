class Batch < ApplicationRecord
  belongs_to :product
  has_many :stock_movements

  # Set when the user says this Batch has no Expiry Date, so that a missing
  # date is always a choice and never a forgotten field.
  attribute :without_expiry_date, :boolean, default: false

  validates :quantity, numericality: { greater_than: 0 }
  validates :expiry_date, presence: true, unless: :without_expiry_date

  # Whether a Consumption already took part of this Batch.
  def consumed?
    stock_movements.consumption.exists?
  end

  after_find { self.without_expiry_date = expiry_date.nil? }
  before_validation { self.expiry_date = nil if without_expiry_date }
end

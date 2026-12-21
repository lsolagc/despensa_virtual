class Product < ApplicationRecord
  UNITS = %w[ unit ].freeze

  # Where the Product's details came from. Open Food Facts data is ODbL, so
  # those Products credit it on screen.
  enum :source, { manual: "manual", open_food_facts: "open_food_facts" }, prefix: :from, validate: true

  has_one_attached :picture
  has_many :batches, dependent: :destroy
  has_many :stock_movements, dependent: :destroy
  has_many :shopping_list_items, dependent: :destroy

  normalizes :name, :brand, :package_size, with: ->(value) { value.strip.presence }
  normalizes :barcode, with: ->(value) { value.gsub(/\s/, "").presence }

  validates :name, presence: true
  BARCODE_FORMAT = /\A\d+\z/

  validates :barcode, uniqueness: true, format: { with: BARCODE_FORMAT }, allow_nil: true
  validates :unit, inclusion: { in: UNITS }
  validates :minimum_stock, numericality: { greater_than: 0 }, allow_nil: true
  validate :picture_is_an_image

  before_save { self.searchable_name = self.class.searchable(name) }
  # A new Minimum Stock can make the Product Running Low, or stop it being.
  after_save { ShoppingList.sync(self) if saved_change_to_minimum_stock? }

  def self.barcode?(text)
    BARCODE_FORMAT.match?(text.to_s)
  end

  # v1 counts whole packages only, so Quantities are shown without decimals
  # even though they are stored as decimals (ADR 0004).
  def self.quantity_with_unit(quantity, unit)
    number = ActiveSupport::NumberHelper.number_to_rounded(quantity, precision: 0, delimiter: ".")
    "#{number} #{I18n.t(unit, scope: :units)}"
  end

  # Lowercase, without accents, so "acucar" finds "Açúcar".
  def self.searchable(text)
    I18n.transliterate(text.to_s).downcase.squish
  end

  private
    def picture_is_an_image
      if picture.attached? && !picture.content_type.to_s.start_with?("image/")
        errors.add(:picture, :not_an_image)
      end
    end
end

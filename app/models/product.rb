class Product < ApplicationRecord
  UNITS = %w[ unit ].freeze

  has_one_attached :picture
  has_many :batches, dependent: :destroy
  has_many :stock_movements, dependent: :destroy

  normalizes :name, :brand, :package_size, with: ->(value) { value.strip.presence }
  normalizes :barcode, with: ->(value) { value.gsub(/\s/, "").presence }

  validates :name, presence: true
  validates :barcode, uniqueness: true, format: { with: /\A\d+\z/ }, allow_nil: true
  validates :unit, inclusion: { in: UNITS }
  validate :picture_is_an_image

  before_save { self.searchable_name = self.class.searchable(name) }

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

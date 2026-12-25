# The household's preferences. There is one user (ADR 0001), so there is
# one row, created with the defaults the first time it is read.
class Settings < ApplicationRecord
  validates :expiry_warning_window, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 365 }
  validates :market_reminder_weekday, inclusion: { in: 0..6 }
  validates :market_reminder_time, format: { with: /\A([01]\d|2[0-3]):[0-5]\d\z/ }

  def self.current
    first_or_create!
  end
end

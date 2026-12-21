module ApplicationHelper
  # v1 counts whole packages only, so Quantities are shown without decimals
  # even though they are stored as decimals (ADR 0004).
  def quantity_with_unit(quantity, unit)
    "#{number_with_precision(quantity, precision: 0, delimiter: ".")} #{t(unit, scope: :units)}"
  end
end

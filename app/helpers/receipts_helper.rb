module ReceiptsHelper
  # "12 UN" or "0,435 KG", as printed: without decimals that say nothing.
  def receipt_quantity(item)
    number = number_with_precision(item.quantity, precision: 3, strip_insignificant_zeros: true)
    [ number, item.unit ].compact_blank.join(" ")
  end
end

module ApplicationHelper
  def quantity_with_unit(quantity, unit)
    Product.quantity_with_unit(quantity, unit)
  end

  def expiry_text(batch, today: Date.current)
    if batch.expiry_date.nil?
      "Sem validade"
    elsif batch.expiry_date < today
      "Venceu em #{l(batch.expiry_date)}"
    else
      "Vence em #{l(batch.expiry_date)}"
    end
  end
end

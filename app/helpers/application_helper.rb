module ApplicationHelper
  def quantity_with_unit(quantity, unit)
    Product.quantity_with_unit(quantity, unit)
  end

  def expiry_text(batch, today: Date.current)
    if batch.expiry_date.nil?
      Batch.human_attribute_name(:without_expiry_date)
    elsif batch.expiry_date < today
      t("batches.expiry.expired_on", date: l(batch.expiry_date))
    else
      t("batches.expiry.expires_on", date: l(batch.expiry_date))
    end
  end
end

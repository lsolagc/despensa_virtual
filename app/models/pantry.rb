# The household's stock rules. Controllers call this module and hold no
# stock logic of their own (see the v1 spec, issue #2).
module Pantry
  extend self

  # Adds a new Batch of +product+. A Batch needs an Expiry Date, unless the
  # user said it has none (salt, toilet paper).
  def restock(product, quantity:, expiry_date: nil, without_expiry_date: false, on: Date.current)
    Batch.transaction do
      batch = product.batches.create(
        quantity: quantity,
        expiry_date: expiry_date,
        without_expiry_date: without_expiry_date,
        restocked_on: on
      )
      record_movement(:restock, batch) if batch.persisted?
      batch
    end
  end

  # Fixes a Restock typed wrong. The correction replaces the original
  # numbers, also in the history, since the wrong ones never happened.
  def correct_restock(batch, quantity:, expiry_date: nil, without_expiry_date: false)
    Batch.transaction do
      if batch.update(quantity: quantity, expiry_date: expiry_date, without_expiry_date: without_expiry_date)
        batch.stock_movements.restock.update_all(quantity: batch.quantity, updated_at: Time.current)
      end
      batch
    end
  end

  # Takes back a Restock that should not have happened, with its history.
  def undo_restock(batch)
    Batch.transaction do
      batch.stock_movements.restock.delete_all
      batch.destroy!
    end
  end

  # Every Product, alphabetically, each with its total Stock in +stock+.
  # Products with no Stock stay listed, so restocking them is quick.
  def products(search: nil)
    products = Product.with_attached_picture
      .left_joins(:batches)
      .group(:id)
      .select("products.*", "COALESCE(SUM(batches.quantity), 0) AS stock")
      .order(:searchable_name)

    if (term = Product.searchable(search)).present?
      products = products.where("products.searchable_name LIKE ?", "%#{Product.sanitize_sql_like(term)}%")
    end

    products
  end

  # Earliest Expiry Date first, Batches without one last.
  def batches_of(product)
    product.batches.order(Arel.sql("expiry_date IS NULL"), :expiry_date, :restocked_on, :id)
  end

  def stock_of(product)
    product.batches.sum(:quantity)
  end

  private
    def record_movement(kind, batch)
      batch.stock_movements.create!(
        kind: kind, product: batch.product, quantity: batch.quantity, occurred_at: Time.current
      )
    end
end

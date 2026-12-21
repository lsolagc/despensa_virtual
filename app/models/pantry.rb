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
      if batch.persisted?
        record_movement(:restock, batch)
        ShoppingList.sync(product)
      end
      batch
    end
  end

  # Fixes a Restock typed wrong. The correction replaces the original
  # numbers, also in the history, since the wrong ones never happened.
  # Once part of the Batch was consumed, the Restock is history: the
  # Batch can only be discarded.
  def correct_restock(batch, quantity:, expiry_date: nil, without_expiry_date: false)
    return refuse_change_after_consumption(batch) if batch.consumed?

    Batch.transaction do
      if batch.update(quantity: quantity, expiry_date: expiry_date, without_expiry_date: without_expiry_date)
        batch.stock_movements.restock.update_all(quantity: batch.quantity, updated_at: Time.current)
        ShoppingList.sync(batch.product)
      end
      batch
    end
  end

  # Takes back a Restock that should not have happened, with its history.
  # Like a correction, refused once part of the Batch was consumed.
  def undo_restock(batch)
    return refuse_change_after_consumption(batch) if batch.consumed?

    Batch.transaction do
      batch.stock_movements.restock.delete_all
      batch.destroy!
      ShoppingList.sync(batch.product)
    end
  end

  # Takes +quantity+ of +product+ out of the Pantry, from the Batch that
  # expires first, and returns the Consumption. Asking for more than the
  # Stock changes nothing and leaves the reason in the Consumption's errors.
  def consume(product, quantity: 1)
    consumption = Consumption.new(product: product, quantity: quantity)

    Batch.transaction do
      next unless consumption.valid?

      remaining = consumption.quantity
      batches_of(product).each do |batch|
        taken = [ remaining, batch.quantity ].min
        record_movement(:consumption, batch, quantity: taken)
        taken == batch.quantity ? batch.destroy! : batch.update!(quantity: batch.quantity - taken)
        remaining -= taken
        break if remaining.zero?
      end
      ShoppingList.sync(product)
    end

    consumption
  end

  # Throws a Batch away, usually because it expired. Unlike undoing a
  # Restock, the Batch did exist, so the history keeps it.
  def discard(batch)
    Batch.transaction do
      record_movement(:discard, batch)
      batch.destroy!
      ShoppingList.sync(batch.product)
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

  # Products whose Stock is below their Minimum Stock, alphabetically, each
  # with its total Stock in +stock+. Products without a Minimum Stock are
  # never Running Low.
  def running_low
    products.where.not(minimum_stock: nil)
      .having("COALESCE(SUM(batches.quantity), 0) < products.minimum_stock")
  end

  def running_low?(product)
    product.minimum_stock.present? && stock_of(product) < product.minimum_stock
  end

  # Batches that expire from +today+ to the end of the Expiry Warning Window
  # (+window+ days, from the settings unless given), earliest first.
  def expiring_soon(today: Date.current, window: Settings.current.expiry_warning_window)
    batches_by_expiry.where(expiry_date: today..(today + window))
  end

  # Batches whose Expiry Date has passed, earliest first. A Batch can still
  # be used on its Expiry Date, so it is Expiring Soon that day, not expired.
  def expired(today: Date.current)
    batches_by_expiry.where(expiry_date: ...today)
  end

  # Earliest Expiry Date first, Batches without one last.
  def batches_of(product)
    product.batches.order(Arel.sql("expiry_date IS NULL"), :expiry_date, :restocked_on, :id)
  end

  def stock_of(product)
    product.batches.sum(:quantity)
  end

  private
    def batches_by_expiry
      Batch.includes(product: { picture_attachment: :blob }).order(:expiry_date, :id)
    end

    def refuse_change_after_consumption(batch)
      batch.errors.add(:base, :consumed)
      batch
    end

    def record_movement(kind, batch, quantity: batch.quantity)
      batch.stock_movements.create!(
        kind: kind, product: batch.product, quantity: quantity, occurred_at: Time.current
      )
    end
end

# Puts what a Receipt says was bought in the Pantry, after the user checked it: a
# Batch for each chosen item. A Product the Pantry doesn't have yet is registered
# with the name on the Receipt. Each Receipt is restocked once.
class ReceiptRestock
  # What the user decided about one item. An empty expiry_date means that the
  # Batch has none: asking about every item of a long Receipt would be worse.
  Line = Data.define(:item, :chosen, :quantity, :expiry_date) do
    def product = item.known_product
  end

  attr_reader :receipt, :lines

  # decisions: by item id, { "chosen" => "1", "quantity" => "2", "expiry_date" => "2027-01-31" }.
  # Without them every item is chosen.
  def initialize(receipt, decisions = nil)
    @receipt = receipt
    @lines = receipt.items.map do |item|
      decision = decisions ? decisions.fetch(item.id.to_s, {}) : { "chosen" => "1" }
      Line.new(item:, chosen: decision["chosen"] == "1", quantity: (decision["quantity"].presence || packages(item)).to_d,
        expiry_date: decision["expiry_date"].presence)
    end
  end

  # Returns false, and changes nothing, when the Receipt was restocked before, no
  # item was chosen or a quantity makes no sense.
  def save
    chosen = lines.select(&:chosen)
    return false if chosen.empty? || chosen.any? { |line| !line.quantity.positive? }

    registered = []
    saved = receipt.with_lock do
      next false if receipt.restocked?

      chosen.each { |line| registered << line.item.product if restock(line) }
      receipt.update!(restocked_at: Time.current)
    end
    ProductDetailsJob.enqueue_for(registered) if saved
    saved
  end

  private
    # The Pantry counts whole packages (ADR 0004), so what was weighed is one.
    def packages(item)
      item.weighed? ? 1 : item.quantity.to_i
    end

    # Returns whether it had to register the Product.
    def restock(line)
      known = line.product
      product = known || Product.create!(name: line.item.name, barcode: line.item.barcode)
      batch = Pantry.restock(product, quantity: line.quantity, expiry_date: line.expiry_date, without_expiry_date: line.expiry_date.nil?)
      raise ActiveRecord::RecordInvalid.new(batch) unless batch.persisted?

      line.item.update!(product: product)
      known.nil?
    end
end

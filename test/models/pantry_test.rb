require "test_helper"

class PantryTest < ActiveSupport::TestCase
  setup do
    @rice = Product.create!(name: "Arroz Tio João 1 kg", barcode: "7893500018469")
  end

  test "a Restock of several units after one scan adds one Batch with that Quantity" do
    batch = Pantry.restock(@rice, quantity: 6, expiry_date: Date.new(2027, 3, 1))

    assert batch.persisted?
    assert_equal 6, batch.quantity
    assert_equal Date.new(2027, 3, 1), batch.expiry_date
    assert_equal 6, Pantry.stock_of(@rice)
  end

  test "the same Product restocked on different days makes separate Batches" do
    Pantry.restock(@rice, quantity: 2, expiry_date: Date.new(2027, 3, 1), on: Date.new(2026, 12, 1))
    Pantry.restock(@rice, quantity: 3, expiry_date: Date.new(2027, 5, 1), on: Date.new(2026, 12, 21))

    assert_equal [ 2, 3 ], Pantry.batches_of(@rice).map(&:quantity)
    assert_equal 5, Pantry.stock_of(@rice)
  end

  test "Batches are listed by Expiry Date, undated ones last" do
    Pantry.restock(@rice, quantity: 1, without_expiry_date: true)
    Pantry.restock(@rice, quantity: 2, expiry_date: Date.new(2027, 5, 1))
    Pantry.restock(@rice, quantity: 3, expiry_date: Date.new(2027, 1, 10))

    assert_equal [ Date.new(2027, 1, 10), Date.new(2027, 5, 1), nil ],
      Pantry.batches_of(@rice).map(&:expiry_date)
  end

  test "a Restock needs an Expiry Date or an explicit no Expiry Date" do
    batch = Pantry.restock(@rice, quantity: 1)

    assert_not batch.persisted?
    assert_includes batch.errors[:expiry_date], "não pode ficar em branco"
    assert_equal 0, Pantry.stock_of(@rice)
  end

  test "a Restock needs a positive Quantity" do
    batch = Pantry.restock(@rice, quantity: 0, expiry_date: Date.new(2027, 3, 1))

    assert_not batch.persisted?
    assert_includes batch.errors[:quantity], "deve ser maior que 0"
  end

  test "every Restock is recorded as a stock movement" do
    travel_to Time.zone.local(2026, 12, 21, 10, 0) do
      Pantry.restock(@rice, quantity: 6, expiry_date: Date.new(2027, 3, 1))
    end

    movement = @rice.stock_movements.sole
    assert movement.restock?
    assert_equal 6, movement.quantity
    assert_equal Time.zone.local(2026, 12, 21, 10, 0), movement.occurred_at
  end

  test "a rejected Restock records no stock movement" do
    Pantry.restock(@rice, quantity: 0, expiry_date: Date.new(2027, 3, 1))

    assert_empty @rice.stock_movements
  end

  test "a wrong Restock can be corrected, and its history says what really came in" do
    batch = Pantry.restock(@rice, quantity: 60, expiry_date: Date.new(2072, 3, 1))

    Pantry.correct_restock(batch, quantity: 6, expiry_date: Date.new(2027, 3, 1))

    assert_equal 6, Pantry.stock_of(@rice)
    assert_equal Date.new(2027, 3, 1), Pantry.batches_of(@rice).sole.expiry_date
    assert_equal [ 6 ], @rice.stock_movements.map(&:quantity)
  end

  test "a correction can say the Batch has no Expiry Date" do
    batch = Pantry.restock(@rice, quantity: 1, expiry_date: Date.new(2027, 3, 1))

    Pantry.correct_restock(batch, quantity: 1, without_expiry_date: true)

    assert_nil Pantry.batches_of(@rice).sole.expiry_date
  end

  test "an invalid correction changes nothing" do
    batch = Pantry.restock(@rice, quantity: 6, expiry_date: Date.new(2027, 3, 1))

    corrected = Pantry.correct_restock(batch, quantity: 0, expiry_date: Date.new(2027, 3, 1))

    assert_includes corrected.errors[:quantity], "deve ser maior que 0"
    assert_equal 6, Pantry.stock_of(@rice)
    assert_equal [ 6 ], @rice.stock_movements.map(&:quantity)
  end

  test "a wrong Restock can be undone, leaving no trace in Stock or history" do
    Pantry.restock(@rice, quantity: 2, expiry_date: Date.new(2027, 1, 1))
    wrong = Pantry.restock(@rice, quantity: 6, expiry_date: Date.new(2027, 3, 1))

    Pantry.undo_restock(wrong)

    assert_equal 2, Pantry.stock_of(@rice)
    assert_equal [ 2 ], @rice.stock_movements.map(&:quantity)
  end

  test "the Pantry lists every Product with its Stock, including Products with none" do
    sugar = Product.create!(name: "Açúcar União 1 kg")
    Pantry.restock(@rice, quantity: 2, expiry_date: Date.new(2027, 1, 1))
    Pantry.restock(@rice, quantity: 3, expiry_date: Date.new(2027, 3, 1))

    stock_by_name = Pantry.products.to_h { |product| [ product.name, product.stock ] }

    assert_equal({ "Arroz Tio João 1 kg" => 5, "Açúcar União 1 kg" => 0 }, stock_by_name)
    assert_equal [ "Açúcar União 1 kg", "Arroz Tio João 1 kg" ], Pantry.products.map(&:name)
    assert_equal 0, Pantry.stock_of(sugar)
  end

  test "the Pantry is searchable by name, ignoring case and accents" do
    Product.create!(name: "Açúcar União 1 kg")
    Product.create!(name: "Café Pilão 500 g")

    assert_equal [ "Açúcar União 1 kg" ], Pantry.products(search: "acucar").map(&:name)
    assert_equal [ "Café Pilão 500 g" ], Pantry.products(search: "PILÃO").map(&:name)
    assert_equal 3, Pantry.products(search: " ").length
  end

  test "a Batch restocked without Expiry Date is known to have none when read back" do
    Pantry.restock(@rice, quantity: 1, without_expiry_date: true)

    assert Pantry.batches_of(@rice).sole.without_expiry_date
  end

  test "a Consumption takes 1 from the Batch with the earliest Expiry Date by default" do
    Pantry.restock(@rice, quantity: 2, expiry_date: Date.new(2027, 5, 1))
    Pantry.restock(@rice, quantity: 3, expiry_date: Date.new(2027, 1, 10))

    consumption = Pantry.consume(@rice)

    assert consumption.errors.none?
    assert_equal [ [ Date.new(2027, 1, 10), 2 ], [ Date.new(2027, 5, 1), 2 ] ],
      Pantry.batches_of(@rice).map { |batch| [ batch.expiry_date, batch.quantity ] }
    assert_equal 4, Pantry.stock_of(@rice)
  end

  test "a Consumption spills over to the next Batch, undated Batches last, and empty Batches leave the Pantry" do
    Pantry.restock(@rice, quantity: 4, without_expiry_date: true)
    Pantry.restock(@rice, quantity: 2, expiry_date: Date.new(2027, 5, 1))
    Pantry.restock(@rice, quantity: 1, expiry_date: Date.new(2027, 1, 10))

    Pantry.consume(@rice, quantity: 4)

    assert_equal [ [ nil, 3 ] ], Pantry.batches_of(@rice).map { |batch| [ batch.expiry_date, batch.quantity ] }
    assert_equal 3, Pantry.stock_of(@rice)
  end

  test "consuming more than the Stock is refused and changes nothing" do
    Pantry.restock(@rice, quantity: 2, expiry_date: Date.new(2027, 1, 10))
    Pantry.restock(@rice, quantity: 1, without_expiry_date: true)

    consumption = Pantry.consume(@rice, quantity: 4)

    assert_includes consumption.errors[:quantity], "é maior que o estoque (3 un.)"
    assert_equal [ 2, 1 ], Pantry.batches_of(@rice).map(&:quantity)
    assert_empty @rice.stock_movements.consumption
  end

  test "a Consumption needs a positive Quantity" do
    Pantry.restock(@rice, quantity: 2, expiry_date: Date.new(2027, 1, 10))

    consumption = Pantry.consume(@rice, quantity: 0)

    assert_includes consumption.errors[:quantity], "deve ser maior que 0"
    assert_equal 2, Pantry.stock_of(@rice)
  end

  test "every Consumption is recorded as stock movements, one per Batch it took from" do
    Pantry.restock(@rice, quantity: 1, expiry_date: Date.new(2027, 1, 10))
    Pantry.restock(@rice, quantity: 5, expiry_date: Date.new(2027, 5, 1))

    travel_to Time.zone.local(2026, 12, 22, 19, 30) do
      Pantry.consume(@rice, quantity: 3)
    end

    movements = @rice.stock_movements.consumption.order(:id)
    assert_equal [ 1, 2 ], movements.map(&:quantity)
    assert movements.all? { |movement| movement.occurred_at == Time.zone.local(2026, 12, 22, 19, 30) }
  end

  test "a discarded Batch leaves the Pantry and the discard is recorded" do
    expired = Pantry.restock(@rice, quantity: 2, expiry_date: Date.new(2026, 12, 1))
    Pantry.restock(@rice, quantity: 3, expiry_date: Date.new(2027, 5, 1))

    Pantry.discard(expired)

    assert_equal [ Date.new(2027, 5, 1) ], Pantry.batches_of(@rice).map(&:expiry_date)
    assert_equal 3, Pantry.stock_of(@rice)
    assert_equal [ 2 ], @rice.stock_movements.discard.map(&:quantity)
  end

  test "a Restock already partly consumed can no longer be corrected or undone, only discarded" do
    batch = Pantry.restock(@rice, quantity: 6, expiry_date: Date.new(2027, 3, 1))
    Pantry.consume(@rice, quantity: 2)

    corrected = Pantry.correct_restock(batch, quantity: 10, expiry_date: Date.new(2027, 3, 1))
    undone = Pantry.undo_restock(batch)

    message = "Este lote já teve baixa. Para tirá-lo da despensa, use Descartar."
    assert_includes corrected.errors[:base], message
    assert_includes undone.errors[:base], message
    assert_equal 4, Pantry.stock_of(@rice)
    assert_equal [ 6 ], @rice.stock_movements.restock.map(&:quantity)
  end

  test "a Product is Running Low when its Stock is below its Minimum Stock, never without one" do
    beans = Product.create!(name: "Feijão Camil 1 kg", minimum_stock: 2)
    oil = Product.create!(name: "Óleo Liza 900 ml", minimum_stock: 2)
    coffee = Product.create!(name: "Café Pilão 500 g", minimum_stock: 1)
    Pantry.restock(beans, quantity: 1, expiry_date: Date.new(2027, 3, 1))
    Pantry.restock(oil, quantity: 2, expiry_date: Date.new(2027, 3, 1))
    Pantry.restock(@rice, quantity: 0.5, expiry_date: Date.new(2027, 3, 1))

    running_low = Pantry.running_low

    assert_equal [ "Café Pilão 500 g", "Feijão Camil 1 kg" ], running_low.map(&:name)
    assert_equal [ 0, 1 ], running_low.map(&:stock)
  end

  test "Batches are Expiring Soon from today until the end of the Expiry Warning Window, earliest first" do
    milk = Product.create!(name: "Leite Italac 1 l")
    Pantry.restock(@rice, quantity: 1, expiry_date: Date.new(2027, 1, 4))
    Pantry.restock(milk, quantity: 2, expiry_date: Date.new(2026, 12, 21))
    Pantry.restock(milk, quantity: 1, expiry_date: Date.new(2027, 1, 5))
    Pantry.restock(milk, quantity: 1, expiry_date: Date.new(2026, 12, 20))
    Pantry.restock(@rice, quantity: 1, without_expiry_date: true)

    expiring_soon = Pantry.expiring_soon(today: Date.new(2026, 12, 21), window: 14)

    assert_equal [ Date.new(2026, 12, 21), Date.new(2027, 1, 4) ], expiring_soon.map(&:expiry_date)
    assert_equal [ "Leite Italac 1 l", "Arroz Tio João 1 kg" ], expiring_soon.map { |batch| batch.product.name }
  end

  test "expired Batches are the ones whose Expiry Date has passed, earliest first" do
    milk = Product.create!(name: "Leite Italac 1 l")
    Pantry.restock(milk, quantity: 1, expiry_date: Date.new(2026, 12, 21))
    Pantry.restock(milk, quantity: 1, expiry_date: Date.new(2026, 12, 20))
    Pantry.restock(@rice, quantity: 1, expiry_date: Date.new(2026, 11, 2))
    Pantry.restock(@rice, quantity: 1, without_expiry_date: true)

    expired = Pantry.expired(today: Date.new(2026, 12, 21))

    assert_equal [ Date.new(2026, 11, 2), Date.new(2026, 12, 20) ], expired.map(&:expiry_date)
  end

  test "Expiring Soon uses the Expiry Warning Window from the settings, 14 days unless changed" do
    Pantry.restock(@rice, quantity: 1, expiry_date: Date.new(2027, 1, 4))
    Pantry.restock(@rice, quantity: 1, expiry_date: Date.new(2027, 1, 20))

    travel_to Date.new(2026, 12, 21) do
      assert_equal 14, Settings.current.expiry_warning_window
      assert_equal [ Date.new(2027, 1, 4) ], Pantry.expiring_soon.map(&:expiry_date)

      Settings.current.update!(expiry_warning_window: 30)

      assert_equal [ Date.new(2027, 1, 4), Date.new(2027, 1, 20) ], Pantry.expiring_soon.map(&:expiry_date)
    end
  end

  test "a Product that becomes Running Low after a Consumption gets a Suggested Item on the Shopping List" do
    Pantry.restock(@rice, quantity: 2, expiry_date: Date.new(2027, 3, 1))
    @rice.update!(minimum_stock: 2)
    assert_empty ShoppingList.items

    Pantry.consume(@rice)

    item = ShoppingList.items.sole
    assert item.suggested?
    assert_equal @rice, item.product
  end

  test "a Product stays on the Shopping List once, however many Consumptions keep it Running Low" do
    Pantry.restock(@rice, quantity: 3, expiry_date: Date.new(2027, 3, 1))
    @rice.update!(minimum_stock: 3)

    Pantry.consume(@rice)
    Pantry.consume(@rice)

    assert_equal [ @rice ], ShoppingList.items.map(&:product)
  end

  test "a Suggested Item leaves the Shopping List when a Restock brings the Stock back before it is bought" do
    Pantry.restock(@rice, quantity: 1, expiry_date: Date.new(2027, 3, 1))
    @rice.update!(minimum_stock: 2)
    Pantry.consume(@rice)
    assert_equal [ @rice ], ShoppingList.items.map(&:product)

    Pantry.restock(@rice, quantity: 2, expiry_date: Date.new(2027, 5, 1))

    assert_empty ShoppingList.items
  end

  test "discarding a Batch can make its Product Running Low and put it on the Shopping List" do
    batch = Pantry.restock(@rice, quantity: 2, expiry_date: Date.new(2026, 12, 1))
    @rice.update!(minimum_stock: 1)

    Pantry.discard(batch)

    assert_equal [ @rice ], ShoppingList.items.map(&:product)
  end

  test "undoing or correcting a Restock keeps the Shopping List in step with the Stock" do
    batch = Pantry.restock(@rice, quantity: 2, expiry_date: Date.new(2027, 3, 1))
    @rice.update!(minimum_stock: 2)

    Pantry.correct_restock(batch, quantity: 1, expiry_date: Date.new(2027, 3, 1))
    assert_equal [ @rice ], ShoppingList.items.map(&:product)

    Pantry.correct_restock(batch, quantity: 3, expiry_date: Date.new(2027, 3, 1))
    assert_empty ShoppingList.items

    Pantry.undo_restock(batch)
    assert_equal [ @rice ], ShoppingList.items.map(&:product)
  end
end

require "test_helper"

class ShoppingListTest < ActiveSupport::TestCase
  setup do
    @rice = Product.create!(name: "Arroz Tio João 1 kg", barcode: "7893500018469")
    Pantry.restock(@rice, quantity: 1, expiry_date: Date.new(2027, 3, 1))
  end

  test "a Minimum Stock above the Stock adds a Suggested Item, and removing it takes the item off" do
    @rice.update!(minimum_stock: 2)
    assert_equal [ @rice ], ShoppingList.items.select(&:suggested?).map(&:product)

    @rice.update!(minimum_stock: nil)
    assert_empty ShoppingList.items
  end

  test "a Manual Item can be free text" do
    item = ShoppingList.add(name: "Pão francês")

    assert item.persisted?
    assert_equal [ "Pão francês" ], ShoppingList.items.map(&:name)
    assert_not item.suggested?
    assert_nil item.product
  end

  test "a Manual Item typed with a known Product's name is an item for that Product" do
    item = ShoppingList.add(name: "arroz tio joao 1 KG")

    assert_equal @rice, item.product
    assert_equal "Arroz Tio João 1 kg", item.name
  end

  test "a Manual Item needs a Product or some text" do
    item = ShoppingList.add(name: "  ")

    assert_not item.persisted?
    assert_includes item.errors[:name], "não pode ficar em branco"
  end

  test "a Product already on the Shopping List is not added again" do
    @rice.update!(minimum_stock: 2)

    item = ShoppingList.add(product: @rice)

    assert_not item.persisted?
    assert_includes item.errors[:product], "já está na lista"
    assert_equal 1, ShoppingList.items.size
  end

  test "a Product added by hand gets no Suggested Item when it becomes Running Low" do
    ShoppingList.add(product: @rice)

    Pantry.consume(@rice)
    @rice.update!(minimum_stock: 2)

    assert_equal [ false ], ShoppingList.items.map(&:suggested?)
  end

  test "items marked as bought can be cleared, and items still to buy stay" do
    bread = ShoppingList.add(name: "Pão francês")
    ShoppingList.add(name: "Café")

    travel_to Time.zone.local(2026, 12, 21, 10, 0) do
      ShoppingList.mark_bought(bread)
    end
    assert bread.bought?
    assert_equal Time.zone.local(2026, 12, 21, 10, 0), bread.bought_at

    ShoppingList.clear_bought

    assert_equal [ "Café" ], ShoppingList.items.map(&:name)
  end

  test "a bought Product that is still Running Low when the list is cleared is suggested again" do
    beans = Product.create!(name: "Feijão Camil 1 kg")
    Pantry.restock(beans, quantity: 5, expiry_date: Date.new(2027, 3, 1))
    @rice.update!(minimum_stock: 2)
    beans.update!(minimum_stock: 2)
    ShoppingList.mark_bought(ShoppingList.items.sole)
    Pantry.restock(@rice, quantity: 2, expiry_date: Date.new(2027, 5, 1))
    Pantry.consume(beans, quantity: 4)
    ShoppingList.mark_bought(ShoppingList.items.find { |item| item.product == beans })

    ShoppingList.clear_bought

    assert_equal [ beans ], ShoppingList.items.map(&:product)
    assert ShoppingList.items.sole.suggested?
  end

  test "items are listed alphabetically, Suggested and Manual together, ignoring accents" do
    ShoppingList.add(name: "Pão francês")
    ShoppingList.add(name: "Óleo de soja")
    @rice.update!(minimum_stock: 2)

    assert_equal [ "Arroz Tio João 1 kg", "Óleo de soja", "Pão francês" ], ShoppingList.items.map(&:name)
  end

  test "a mistaken bought mark can be taken back" do
    bread = ShoppingList.add(name: "Pão francês")
    ShoppingList.mark_bought(bread)

    ShoppingList.unmark_bought(bread)
    ShoppingList.clear_bought

    assert_equal [ "Pão francês" ], ShoppingList.items.map(&:name)
  end

  test "a Manual Item can be removed, a Suggested Item only leaves when the Stock recovers or it is bought" do
    bread = ShoppingList.add(name: "Pão francês")
    @rice.update!(minimum_stock: 2)
    suggested = ShoppingList.items.find(&:suggested?)

    assert ShoppingList.remove(bread)
    assert_not ShoppingList.remove(suggested)

    assert_equal [ suggested ], ShoppingList.items
  end
end

require "test_helper"

class ProductTest < ActiveSupport::TestCase
  test "Manual Registration needs only a name" do
    product = Product.create!(name: "Banana prata")

    assert_nil product.barcode
    assert_equal "manual", product.source
    assert_equal "unit", product.unit
  end

  test "a Product needs a name" do
    product = Product.new(brand: "Tio João")

    assert_not product.valid?
    assert_includes product.errors[:name], "não pode ficar em branco"
  end

  test "a Barcode belongs to one Product only" do
    Product.create!(name: "Arroz Tio João 1 kg", barcode: "7893500018469")
    duplicate = Product.new(name: "Outro arroz", barcode: "7893500018469")

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:barcode], "já está em uso"
  end

  test "many Products can have no Barcode" do
    Product.create!(name: "Banana prata", barcode: "")
    Product.create!(name: "Feijão a granel", barcode: "  ")

    assert_equal 2, Product.where(barcode: nil).count
  end

  test "a Barcode has only digits" do
    product = Product.new(name: "Arroz", barcode: "78935-0001")

    assert_not product.valid?
    assert_includes product.errors[:barcode], "não é válido"
  end

  test "a Product's picture is a photo" do
    product = Product.new(name: "Arroz")
    product.picture.attach(io: StringIO.new("not a photo"), filename: "notes.txt", content_type: "text/plain")

    assert_not product.valid?
    assert_includes product.errors[:picture], "precisa ser uma imagem"
  end

  test "a Product can have a photo taken during Manual Registration" do
    product = Product.new(name: "Arroz")
    product.picture.attach(io: file_fixture("product.png").open, filename: "product.png")

    assert product.save
    assert product.picture.attached?
  end
end

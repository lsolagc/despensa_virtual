require "application_system_test_case"

class ConsumptionSystemTest < ApplicationSystemTestCase
  test "scan a Product and consume 1 from the Batch that expires first" do
    nutella = Product.create!(name: "Nutella 400 g", barcode: "3017620422003")
    Pantry.restock(nutella, quantity: 2, expiry_date: Date.new(2027, 5, 1))
    Pantry.restock(nutella, quantity: 1, expiry_date: Date.new(2027, 1, 10))

    visit root_url
    click_on "Dar baixa"
    attach_file "Escolher foto do código", file_fixture("barcodes/ean13_3017620422003.jpg"), make_visible: true

    assert_selector "h1", text: "Dar baixa"
    assert_text "Nutella 400 g"
    assert_field "Quantidade", with: "1"
    click_on "Registrar baixa"

    assert_text "Baixa registrada."
    assert_text "Estoque: 2 un."
    assert_no_text "Vence em 10/01/2027"
    assert_text "Vence em 01/05/2027"
  end
end

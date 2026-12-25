require "application_system_test_case"

class ShoppingListSystemTest < ApplicationSystemTestCase
  test "a Running Low Product is suggested, bought at the market and restocked by scanning it" do
    Product.create!(name: "Arroz Tio João 1 kg", barcode: "7893500018469", minimum_stock: 2)

    visit root_url
    click_on "Lista"

    within "#to-buy li", text: "Arroz Tio João 1 kg" do
      assert_text "Acabando: 0 un. de 2 un."
      click_on "Comprei"
    end

    assert_text "Comprado: Arroz Tio João 1 kg."
    within "#bought li", text: "Arroz Tio João 1 kg" do
      click_on "Dar entrada"
    end

    fill_in "Ou digite o código de barras", with: "7893500018469"
    click_on "Buscar produto"
    fill_in "Quantidade", with: "3"
    check "Sem validade"
    click_on "Dar entrada"

    assert_text "Entrada registrada."
    assert_text "Estoque: 3 un."

    click_on "Lista"
    accept_confirm { click_on "Limpar comprados" }

    assert_text "Nada para comprar."
    assert_no_text "Arroz Tio João 1 kg"
  end

  test "add Manual Items by name or from a Product, and remove one" do
    beans = Product.create!(name: "Feijão Camil 1 kg")

    visit product_url(beans)
    click_on "Pôr na lista"
    assert_text "Feijão Camil 1 kg está na lista."

    fill_in "Item", with: "Pão francês"
    click_on "Adicionar"

    within "#to-buy" do
      assert_text "Feijão Camil 1 kg"
      assert_text "Pão francês"
      within "li", text: "Pão francês" do
        click_on "Remover"
      end
      assert_no_text "Pão francês"
    end
  end
end

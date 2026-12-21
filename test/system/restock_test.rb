require "application_system_test_case"

class RestockTest < ApplicationSystemTestCase
  test "register a Product by hand, restock it and see its Stock in the Pantry" do
    visit root_url
    click_on "Cadastrar produto"

    fill_in "Nome", with: "Arroz Tio João 1 kg"
    fill_in "Marca", with: "Tio João"
    fill_in "Código de barras", with: "7893500018469"
    fill_in "Embalagem", with: "1 kg"
    click_on "Salvar produto"

    assert_text "Produto cadastrado."
    fill_in "Quantidade", with: "6"
    fill_in "Validade", with: Date.new(2027, 3, 1)
    click_on "Dar entrada"

    assert_text "Entrada registrada."
    assert_selector "h1", text: "Arroz Tio João 1 kg"
    assert_text "Estoque: 6 un."
    assert_text "Vence em 01/03/2027"

    click_on "Despensa"
    within "#products" do
      assert_text "Arroz Tio João 1 kg"
      assert_text "6 un."
    end
  end
end

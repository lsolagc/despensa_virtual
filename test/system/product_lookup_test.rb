require "application_system_test_case"

class ProductLookupSystemTest < ApplicationSystemTestCase
  test "an unknown Barcode is looked up, reviewed, saved and restocked; typed again it goes straight to Restock" do
    stub_request(:get, %r{\Ahttps://world\.openfoodfacts\.org/api/v2/product/3017620422003})
      .to_return(body: file_fixture("open_food_facts/found.json").read, headers: { "Content-Type" => "application/json" })
    stub_request(:get, %r{\Ahttps://images\.openfoodfacts\.org/})
      .to_return(body: file_fixture("product.png").binread, headers: { "Content-Type" => "image/png" })

    visit root_url
    fill_in "Ou digite o código de barras", with: "3017620422003"
    click_on "Buscar produto"

    assert_text "Dados: Open Food Facts"
    assert_field "Nome", with: "Nutella"
    assert_field "Marca", with: "Ferrero"
    assert_field "Embalagem", with: "400g"
    assert_selector "img.picture"
    fill_in "Nome", with: "Creme de avelã Nutella"
    click_on "Salvar produto"

    assert_text "Produto cadastrado."
    fill_in "Quantidade", with: "2"
    check "Sem validade"
    click_on "Dar entrada"

    assert_selector "h1", text: "Creme de avelã Nutella"
    assert_text "Estoque: 2 un."
    assert_text "Dados: Open Food Facts"
    assert_selector "img.picture"

    click_on "Início"
    fill_in "Ou digite o código de barras", with: "3017620422003"
    click_on "Buscar produto"

    assert_selector "h1", text: "Dar entrada"
    assert_text "Creme de avelã Nutella"
  end

  test "a Barcode Open Food Facts doesn't know opens Manual Registration with the Barcode filled in" do
    stub_request(:get, %r{\Ahttps://world\.openfoodfacts\.org/api/v2/product/})
      .to_return(status: 404, body: file_fixture("open_food_facts/not_found.json").read)

    visit root_url
    fill_in "Ou digite o código de barras", with: "12345678"
    click_on "Buscar produto"

    assert_text "Não encontramos este código no Open Food Facts."
    assert_field "Nome", with: ""
    assert_field "Código de barras", with: "12345678"
    assert_no_text "Dados: Open Food Facts"
  end
end

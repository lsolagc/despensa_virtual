require "application_system_test_case"
require "receipt_test_helper"

class ReceiptSystemTest < ApplicationSystemTestCase
  include ReceiptTestHelper

  test "a Receipt is read from a photo, checked and put in the Pantry" do
    stub_tax_office
    Product.create!(name: "Tang laranja", barcode: "7622210571687")

    visit root_url
    click_on "Ler nota"
    attach_file "Foto da nota", receipt_photo
    click_on "Ler nota", id: "read-receipt"

    assert_selector "h1", text: "Nota lida"
    assert_text "SUPERMERCADO EXEMPLO LTDA"
    assert_text "24/12/2026"
    within("#receipt-items li", text: "SUCO PO TANG LARANJA 18G") do
      assert_text "12 UN × R$ 1,19"
      assert_text "R$ 14,28"
    end
    assert_text "0,435 KG × R$ 6,99"
    assert_text "Desconto de R$ 7,22"
    assert_text "R$ 1.040,00"

    click_on "Dar entrada na despensa"
    assert_text "Já cadastrado: Tang laranja"
    within("li", text: "SUCO PO TANG LARANJA 18G") { fill_in "Validade", with: Date.new(2027, 6, 30) }
    uncheck "BANANA PRATA KG"
    click_on "Dar entrada"

    assert_text "Entrada registrada."
    assert_no_link "Dar entrada na despensa"
    assert_nil Product.find_by(name: "BANANA PRATA KG")

    click_on "Despensa"
    click_on "Tang laranja"
    assert_text "Estoque: 12 un."
    assert_text "Vence em 30/06/2027"
    within("#prices") { assert_text "R$ 1,19" }
  end

  test "when the Barcodes don't come the user can ask for them again" do
    stub_tax_office details: nil

    visit new_receipt_url
    attach_file "Foto da nota", receipt_photo
    click_on "Ler nota", id: "read-receipt"
    assert_text "não mandou os códigos de barras"
    assert_no_link "Dar entrada na despensa"

    stub_tax_office
    click_on "Buscar códigos de barras"
    assert_text "Códigos de barras encontrados."
    assert_link "Dar entrada na despensa"
  end

  test "when the site can't be read the user can open the Receipt there" do
    stub_tax_office page: "captcha.html"

    visit new_receipt_url
    attach_file "Foto da nota", receipt_photo
    click_on "Ler nota", id: "read-receipt"

    assert_text "não conseguimos tirar os itens"
    assert_link "Abrir a nota no site da Secretaria da Fazenda"
  end

  test "a photo without a QR code says so" do
    visit new_receipt_url
    attach_file "Foto da nota", file_fixture("product.png")
    click_on "Ler nota", id: "read-receipt"

    assert_text "Não encontramos o QR code"
  end
end

require "application_system_test_case"

class ReceiptSystemTest < ApplicationSystemTestCase
  SITE = %r{\Ahttps://www\.nfce\.fazenda\.sp\.gov\.br/}

  test "a photo of a Receipt shows what was bought, how much of it and what was paid" do
    stub_request(:get, SITE).to_return(body: file_fixture("receipts/page.html").read)

    visit root_url
    click_on "Ler nota"
    attach_file "Foto da nota", file_fixture("receipts/bent.jpg")
    click_on "Ler nota", id: "read-receipt"

    assert_selector "h1", text: "Nota lida"
    assert_text "SUPERMERCADO EXEMPLO LTDA"
    assert_text "24/12/2026"
    within("#receipt-items li", text: "SUCO PO TANG LARANJA 18G") do
      assert_text "12 UN × R$ 1,19"
      assert_text "R$ 14,28"
    end
    assert_text "0,435 KG × R$ 6,99"
    assert_text "R$ 1.047,22"
    assert_text "R$ 7,22"
    assert_text "R$ 1.040,00"
  end

  test "when the site can't be read the user can open the Receipt there" do
    stub_request(:get, SITE).to_return(body: file_fixture("receipts/captcha.html").read)

    visit new_receipt_url
    attach_file "Foto da nota", file_fixture("receipts/bent.jpg")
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

require "application_system_test_case"

class AlertsTest < ApplicationSystemTestCase
  test "give a Product a Minimum Stock and see it Running Low on the home screen" do
    rice = Product.create!(name: "Arroz Tio João 1 kg")
    Pantry.restock(rice, quantity: 1, expiry_date: 1.year.from_now.to_date)

    visit product_url(rice)
    click_on "Editar produto"
    fill_in "Estoque mínimo", with: "3"
    click_on "Salvar produto"

    assert_text "Produto atualizado."
    assert_text "Estoque mínimo: 3 un."

    click_on "Início"
    within "#running-low" do
      assert_text "Arroz Tio João 1 kg"
      assert_text "1 un. de 3 un."
    end
  end

  test "see Expiring Soon and expired Batches on the home screen, and widen the Expiry Warning Window" do
    milk = Product.create!(name: "Leite Italac 1 l")
    beans = Product.create!(name: "Feijão Camil 1 kg")
    yogurt = Product.create!(name: "Iogurte Batavo")
    Pantry.restock(milk, quantity: 2, expiry_date: 3.days.from_now.to_date)
    Pantry.restock(beans, quantity: 1, expiry_date: 20.days.from_now.to_date)
    Pantry.restock(yogurt, quantity: 1, expiry_date: 2.days.ago.to_date)

    visit root_url

    within "#expiring-soon" do
      assert_text "Leite Italac 1 l"
      assert_text "Vence em #{I18n.l(3.days.from_now.to_date)}"
      assert_no_text "Feijão Camil 1 kg"
    end
    within "#expired" do
      assert_text "Iogurte Batavo"
      assert_text "Venceu em #{I18n.l(2.days.ago.to_date)}"
    end

    click_on "Ajustes"
    assert_field "Aviso de validade (dias)", with: "14"
    fill_in "Aviso de validade (dias)", with: "30"
    click_on "Salvar ajustes"

    assert_text "Ajustes salvos."
    click_on "Início"
    within "#expiring-soon" do
      assert_text "Feijão Camil 1 kg"
    end
  end
end

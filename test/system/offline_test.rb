require "application_system_test_case"

# The phone keeps the last synced Shopping List for the market, where there
# may be no signal or the server at home may be off (ADR 0001).
class OfflineSystemTest < ApplicationSystemTestCase
  # Stands in for the server at home going out of reach: while it is down,
  # every connection is dropped without an answer, as when the phone has no
  # signal. Chrome's offline emulation does not reach service workers.
  class ServerSwitch
    class_attribute :down, default: false

    def initialize(app)
      @app = app
    end

    def call(env)
      return @app.call(env) unless down

      env["rack.hijack"].call.close
      [ -1, {}, [] ]
    end
  end

  class_attribute :switched_app

  setup do
    @app = Capybara.app
    Capybara.app = (self.class.switched_app ||= ServerSwitch.new(@app))
  end

  teardown do
    go_online
    Capybara.app = @app
  end

  test "the last synced Shopping List stays readable offline" do
    ShoppingList.add(name: "Pão francês")

    travel_to Time.zone.local(2026, 12, 21, 15, 25) do
      visit shopping_list_url
      wait_for_service_worker
    end

    go_offline
    visit shopping_list_url

    within "#to-buy" do
      assert_text "Pão francês"
    end
    assert_text "Sem conexão. Lista da última sincronização: 21/12 às 15:25."
    assert_no_button "Comprei"
    assert_no_field "Item"
  end

  test "other screens show a friendly offline message" do
    visit shopping_list_url
    wait_for_service_worker

    go_offline
    click_on "Despensa"

    assert_selector "h1", text: "Sem conexão"
    assert_text "Confira se o Tailscale está ativo e se o PC de casa está ligado."

    click_on "Ver a lista de compras"
    assert_selector "h1", text: "Lista de compras"
    assert_text "Sem conexão. Lista da última sincronização"
  end

  test "changes made online, on the list or elsewhere, refresh the offline copy" do
    rice = Product.create!(name: "Arroz Tio João 1 kg", minimum_stock: 2)

    visit shopping_list_url
    wait_for_service_worker
    fill_in "Item", with: "Pão francês"
    click_on "Adicionar"
    assert_text "Pão francês está na lista."

    visit new_product_batch_url(rice)
    fill_in "Quantidade", with: "3"
    check "Sem validade"
    click_on "Dar entrada"
    assert_text "Entrada registrada."

    go_offline
    visit shopping_list_url

    assert_text "Sem conexão. Lista da última sincronização"
    within "#to-buy" do
      assert_text "Pão francês"
      assert_no_text "Arroz Tio João 1 kg"
    end
  end

  private
    def wait_for_service_worker
      assert page.evaluate_async_script(<<~JS), "the service worker never took control of the page"
        const done = arguments[0]
        if (navigator.serviceWorker.controller) return done(true)
        navigator.serviceWorker.addEventListener("controllerchange", () => done(true))
        setTimeout(() => done(false), 10000)
      JS
    end

    def go_offline
      ServerSwitch.down = true
    end

    def go_online
      ServerSwitch.down = false
    end
end

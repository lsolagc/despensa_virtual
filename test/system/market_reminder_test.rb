require "application_system_test_case"

class MarketReminderSystemTest < ApplicationSystemTestCase
  # Headless Chrome can't reach a real push service, so the page gets a
  # stand-in for the browser's Notification permission and PushManager that
  # hands out a PushSubscription shaped as the Push API defines it.
  FAKE_PUSH = <<~JS
    (() => {
      const endpoint = "https://fcm.googleapis.com/fcm/send/fake-phone"
      const subscribed = () => sessionStorage.getItem("fakePush") === "on"
      const subscription = {
        endpoint,
        toJSON: () => ({ endpoint, expirationTime: null, keys: {
          p256dh: "BNcRdreALRFXTkOOUHK1EtK2wtaz5Ry4YfYCA_0QTpQtUbVlUls0VJXg7A8u-Ts1XbjhazAkj7I99e8QcYP7DkM",
          auth: "tBHItJI5svbpez7KI4CCXg"
        } }),
        unsubscribe: async () => { sessionStorage.removeItem("fakePush"); return true }
      }
      let permission = "default"
      Object.defineProperty(Notification, "permission", { get: () => permission })
      Notification.requestPermission = async () => (permission = "granted")
      PushManager.prototype.subscribe = async () => { sessionStorage.setItem("fakePush", "on"); return subscription }
      PushManager.prototype.getSubscription = async () => (subscribed() ? subscription : null)
    })()
  JS

  setup do
    page.driver.browser.evaluate_on_new_document(FAKE_PUSH)
  end

  test "choosing the day and time and turning the Market Reminder on for this phone" do
    visit edit_settings_url
    select "Sexta-feira", from: "Dia do lembrete"
    fill_in "Horário do lembrete", with: "18:30"
    click_on "Salvar ajustes"

    assert_text "Ajustes salvos."
    assert_select "Dia do lembrete", selected: "Sexta-feira"
    assert_field "Horário do lembrete", with: "18:30"
    assert_text "Nenhum aparelho recebe o lembrete."

    click_on "Ativar lembrete neste celular"
    assert_text "1 aparelho recebe o lembrete."
    assert_text "O lembrete está ativado neste celular."

    click_on "Desativar neste celular"
    assert_text "Nenhum aparelho recebe o lembrete."
    assert_text "O lembrete não está ativado neste celular."
  end
end

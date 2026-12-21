import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// Turns the Market Reminder on or off on this device: asks to show
// notifications, subscribes to the browser's push service with the app's
// public VAPID key and saves the subscription on the server.
export default class extends Controller {
  static targets = [ "status", "enable", "disable" ]
  static values = { publicKey: String, url: String }

  async connect() {
    if (!("serviceWorker" in navigator && "PushManager" in window && "Notification" in window)) {
      this.show("Este navegador não recebe notificações. No celular, abra a Despensa pelo endereço https do Tailscale, no Chrome.")
    } else if (Notification.permission === "denied") {
      this.show("As notificações da Despensa estão bloqueadas. Libere nas configurações do site, no Chrome.")
    } else if (await this.subscription()) {
      this.show("O lembrete está ativado neste celular.", this.disableTarget)
    } else {
      this.show("O lembrete não está ativado neste celular.", this.enableTarget)
    }
  }

  async enable() {
    if (await Notification.requestPermission() !== "granted") return this.connect()

    try {
      const registration = await navigator.serviceWorker.ready
      const subscription = await registration.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: this.publicKeyValue })
      await this.send("POST", { push_subscription: subscription.toJSON() })
      Turbo.visit(location.href, { action: "replace" })
    } catch {
      this.show("Não foi possível ativar o lembrete. Confira a conexão e tente de novo.", this.enableTarget)
    }
  }

  async disable() {
    const subscription = await this.subscription()
    if (subscription) {
      await this.send("DELETE", { endpoint: subscription.endpoint })
      await subscription.unsubscribe()
    }
    Turbo.visit(location.href, { action: "replace" })
  }

  async subscription() {
    const registration = await navigator.serviceWorker.getRegistration()
    return registration?.pushManager.getSubscription()
  }

  async send(method, body) {
    const response = await fetch(this.urlValue, {
      method,
      headers: { "Content-Type": "application/json", "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content },
      body: JSON.stringify(body)
    })
    if (!response.ok) throw new Error(`Push subscription not saved: ${response.status}`)
  }

  show(message, button) {
    this.statusTarget.textContent = message
    this.enableTarget.hidden = button !== this.enableTarget
    this.disableTarget.hidden = button !== this.disableTarget
  }
}

import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// Turns the Market Reminder on or off on this device: asks to show
// notifications, subscribes to the browser's push service with the app's
// public VAPID key and saves the subscription on the server.
export default class extends Controller {
  static targets = [ "status", "enable", "disable" ]
  static values = { publicKey: String, url: String, messages: Object }

  async connect() {
    if (!("serviceWorker" in navigator && "PushManager" in window && "Notification" in window)) {
      this.show("unsupported")
    } else if (Notification.permission === "denied") {
      this.show("blocked")
    } else if (await this.subscription()) {
      this.show("enabled", this.disableTarget)
    } else {
      this.show("disabled", this.enableTarget)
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
      this.show("failed", this.enableTarget)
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

  // key: one of market_reminder.settings.messages in the locale files.
  show(key, button) {
    this.statusTarget.textContent = this.messagesValue[key]
    this.enableTarget.hidden = button !== this.enableTarget
    this.disableTarget.hidden = button !== this.disableTarget
  }
}

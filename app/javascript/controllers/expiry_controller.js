import { Controller } from "@hotwired/stimulus"

// "Sem validade" turns the Expiry Date field off, so the two never disagree.
export default class extends Controller {
  static targets = [ "date", "toggle" ]

  connect() {
    this.toggle()
  }

  toggle() {
    this.dateTarget.disabled = this.toggleTarget.checked
    if (this.toggleTarget.checked) this.dateTarget.value = ""
  }
}

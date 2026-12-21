import { Controller } from "@hotwired/stimulus"
import { readBarcode } from "barcode_reader"

// Fills a Barcode field from a photo or the live camera and submits its form,
// so the read Barcode takes the same path as a typed one.
export default class extends Controller {
  static targets = [ "input", "photo", "camera", "video", "status" ]
  static values = { wasmUrl: String }

  connect() {
    if (!this.cameraAvailable) {
      this.cameraTarget.hidden = true
      this.say("A câmera ao vivo só funciona com conexão segura (HTTPS). Use “Tirar foto” ou digite o código.")
    }
  }

  disconnect() {
    this.stopCamera()
  }

  async readPhoto() {
    const [ photo ] = this.photoTarget.files
    if (!photo) return

    this.say("Lendo o código de barras…")
    try {
      const barcode = await this.read(photo)
      if (barcode) {
        this.found(barcode)
      } else {
        this.say("Não encontramos um código de barras nesta foto. Tente de novo mais de perto ou digite o código.")
      }
    } catch (error) {
      console.error(error)
      this.say("Não conseguimos ler a foto. Digite o código de barras.")
    } finally {
      this.photoTarget.value = ""
    }
  }

  async toggleCamera() {
    if (this.stream) return this.stopCamera()

    try {
      this.stream = await navigator.mediaDevices.getUserMedia({ video: { facingMode: { ideal: "environment" } }, audio: false })
    } catch (error) {
      console.error(error)
      this.say(error.name === "NotAllowedError" ?
        "Sem permissão para usar a câmera. Libere a câmera para este site ou use “Tirar foto”." :
        "Não conseguimos abrir a câmera. Use “Tirar foto” ou digite o código.")
      return
    }

    this.videoTarget.srcObject = this.stream
    this.videoTarget.hidden = false
    await this.videoTarget.play()
    this.cameraTarget.textContent = "Parar câmera"
    this.say("Aponte a câmera para o código de barras.")
    this.scanVideo()
  }

  stopCamera() {
    clearTimeout(this.nextScan)
    this.stream?.getTracks().forEach(track => track.stop())
    this.stream = null
    if (!this.hasVideoTarget) return

    this.videoTarget.srcObject = null
    this.videoTarget.hidden = true
    this.cameraTarget.textContent = "Usar câmera"
  }

  async scanVideo() {
    if (!this.stream) return

    if (this.videoTarget.readyState >= HTMLMediaElement.HAVE_CURRENT_DATA) {
      try {
        const barcode = await this.read(this.videoTarget)
        if (barcode && this.stream) return this.found(barcode)
      } catch (error) {
        console.error(error)
      }
    }
    this.nextScan = setTimeout(() => this.scanVideo(), 200)
  }

  found(barcode) {
    this.stopCamera()
    this.inputTarget.value = barcode
    this.say(`Código lido: ${barcode}`)
    this.inputTarget.form.requestSubmit()
  }

  read(source) {
    return readBarcode(source, { wasmUrl: this.wasmUrlValue })
  }

  say(message) {
    this.statusTarget.textContent = message
  }

  get cameraAvailable() {
    return window.isSecureContext && !!navigator.mediaDevices?.getUserMedia
  }
}

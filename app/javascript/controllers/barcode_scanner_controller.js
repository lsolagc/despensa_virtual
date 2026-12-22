import { Controller } from "@hotwired/stimulus"
import { readBarcode } from "barcode_reader"

// Fills a Barcode field from a photo or the live camera and submits its form,
// so the read Barcode takes the same path as a typed one.
export default class extends Controller {
  static targets = [ "input", "photo", "camera", "video", "status" ]
  static values = { wasmUrl: String, messages: Object }

  connect() {
    if (!this.cameraAvailable) {
      this.cameraTarget.hidden = true
      this.say("camera_needs_https")
    }
  }

  disconnect() {
    this.stopCamera()
  }

  async readPhoto() {
    const [ photo ] = this.photoTarget.files
    if (!photo) return

    this.say("reading_photo")
    try {
      const barcode = await this.read(photo)
      if (barcode) {
        this.found(barcode)
      } else {
        this.say("not_found_in_photo")
      }
    } catch (error) {
      console.error(error)
      this.say("photo_failed")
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
      this.say(error.name === "NotAllowedError" ? "camera_denied" : "camera_failed")
      return
    }

    this.videoTarget.srcObject = this.stream
    this.videoTarget.hidden = false
    await this.videoTarget.play()
    this.cameraTarget.textContent = this.messagesValue.stop_camera
    this.say("point_camera")
    this.scanVideo()
  }

  stopCamera() {
    clearTimeout(this.nextScan)
    this.stream?.getTracks().forEach(track => track.stop())
    this.stream = null
    if (!this.hasVideoTarget) return

    this.videoTarget.srcObject = null
    this.videoTarget.hidden = true
    this.cameraTarget.textContent = this.messagesValue.start_camera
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
    this.say("found", { barcode })
    this.inputTarget.form.requestSubmit()
  }

  read(source) {
    return readBarcode(source, { wasmUrl: this.wasmUrlValue })
  }

  // key: one of shared.barcode_scanner.messages in the locale files.
  say(key, interpolations = {}) {
    this.statusTarget.textContent = this.messagesValue[key]
      .replace(/%\{(\w+)\}/g, (_, name) => interpolations[name])
  }

  get cameraAvailable() {
    return window.isSecureContext && !!navigator.mediaDevices?.getUserMedia
  }
}

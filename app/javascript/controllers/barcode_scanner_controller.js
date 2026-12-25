import { Controller } from "@hotwired/stimulus"
import { readBarcode } from "barcode_reader"

// Without a size browsers open the camera in 640x480, too coarse to tell a
// Barcode's bars apart unless it is so close that it is out of focus.
const CAMERA = { facingMode: { ideal: "environment" }, width: { ideal: 1920 }, height: { ideal: 1080 } }
const HINT_AFTER = 8000 // ms

// Fills a Barcode field from a photo or the live camera and submits its form,
// so the read Barcode takes the same path as a typed one.
export default class extends Controller {
  static targets = [ "input", "photo", "camera", "view", "video", "status" ]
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
      this.stream = await navigator.mediaDevices.getUserMedia({ video: CAMERA })
    } catch (error) {
      console.error(error)
      this.say(error.name === "NotAllowedError" ? "camera_denied" : "camera_failed")
      return
    }

    this.videoTarget.srcObject = this.stream
    // Facing the user, as a webcam does, it has to move like a mirror to aim at the guide.
    const [ camera ] = this.stream.getVideoTracks()
    this.videoTarget.classList.toggle("mirrored", camera.getSettings().facingMode !== "environment")
    this.viewTarget.hidden = false
    await this.videoTarget.play()
    this.cameraTarget.textContent = this.messagesValue.close_camera
    this.say("point_camera")
    this.hint = setTimeout(() => this.say("still_reading"), HINT_AFTER)
    this.scanVideo()
  }

  stopCamera() {
    clearTimeout(this.nextScan)
    clearTimeout(this.hint)
    this.stream?.getTracks().forEach(track => track.stop())
    this.stream = null
    if (!this.hasVideoTarget) return

    this.videoTarget.srcObject = null
    this.viewTarget.hidden = true
    this.cameraTarget.textContent = this.messagesValue.start_camera
    this.statusTarget.textContent = ""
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

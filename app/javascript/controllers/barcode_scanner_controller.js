import { Controller } from "@hotwired/stimulus"
import { readBarcode } from "barcode_reader"

// Without a size browsers open the camera in 640x480, too coarse to tell a
// Barcode's bars apart unless it is so close that it is out of focus.
const CAMERA = { facingMode: { ideal: "environment" }, width: { ideal: 1920 }, height: { ideal: 1080 } }
const ASK_SERVER_AFTER = 500 // ms
const HINT_AFTER = 8000 // ms
const ZOOM = 2.5 // how much .scanner-view enlarges the picture

// Fills a Barcode field from a photo or the live camera and submits its form,
// so the read Barcode takes the same path as a typed one.
export default class extends Controller {
  static targets = [ "input", "photo", "camera", "view", "video", "status" ]
  static values = { wasmUrl: String, readingUrl: String, messages: Object }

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
    this.nextQuestion = setTimeout(() => this.askServer(), ASK_SERVER_AFTER)
  }

  stopCamera() {
    clearTimeout(this.nextScan)
    clearTimeout(this.hint)
    clearTimeout(this.nextQuestion)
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

  // Easy Barcodes are read by now. For shiny or blurred packs the server tries
  // harder on what the guide shows (ADR 0005). Unless it reads a picture
  // clearly, two in a row have to agree.
  async askServer(previous = null) {
    const stream = this.stream
    let reading = {}
    try {
      const response = await fetch(this.readingUrlValue, {
        method: "POST",
        headers: { "Content-Type": "image/jpeg", "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content },
        body: await this.guidedPicture()
      })
      if (response.ok) reading = await response.json()
    } catch (error) {
      console.error(error)
    }
    if (this.stream !== stream) return
    const { barcode, clear } = reading
    if (barcode && (clear || barcode === previous)) return this.found(barcode)
    this.nextQuestion = setTimeout(() => this.askServer(barcode ?? previous), 50)
  }

  guidedPicture() {
    const { videoWidth, videoHeight } = this.videoTarget
    const height = Math.min(videoHeight, videoWidth * 3 / 4) / ZOOM
    const width = height * 4 / 3
    const canvas = new OffscreenCanvas(width, height)
    canvas.getContext("2d").drawImage(this.videoTarget, (width - videoWidth) / 2, (height - videoHeight) / 2)
    return canvas.convertToBlob({ type: "image/jpeg", quality: 0.95 })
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

// Reads a Barcode on the phone, never on the server (ADR 0003): with the
// browser's Barcode Detection API where it reads EANs, otherwise with ZXing
// compiled to WebAssembly, which is only downloaded when it is needed.
const FORMATS = [ "ean_13", "ean_8", "upc_a", "upc_e" ]

let detector

// source: an image file, a <video> showing the camera, or anything else
// BarcodeDetector#detect accepts. Resolves to the Barcode's digits, or null.
export async function readBarcode(source, { wasmUrl }) {
  detector ||= createDetector(wasmUrl).catch(error => {
    detector = null
    throw error
  })
  const [ barcode ] = await (await detector).detect(source)
  return barcode?.rawValue ?? null
}

async function createDetector(wasmUrl) {
  if ("BarcodeDetector" in window) {
    const supported = await window.BarcodeDetector.getSupportedFormats()
    if (supported.includes("ean_13") && supported.includes("ean_8")) {
      return new window.BarcodeDetector({ formats: FORMATS.filter(format => supported.includes(format)) })
    }
  }

  const { BarcodeDetector, prepareZXingModule } = await import("barcode-detector")
  prepareZXingModule({
    overrides: { locateFile: (path, prefix) => path.endsWith(".wasm") ? wasmUrl : prefix + path }
  })
  return new BarcodeDetector({ formats: FORMATS })
}

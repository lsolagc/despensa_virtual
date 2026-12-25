# Barcodes decoded on the device, Products from open data, no AI

The product must use no AI and cost nothing to run. So a Product is identified only by its Barcode: the phone's browser decodes it from the live camera or from a photo (Barcode Detection API, with a ZXing WebAssembly fallback), and Product Lookup asks Open Food Facts. When the lookup finds nothing, the user does a Manual Registration with a photo. Every Product is stored locally, so each one is looked up or registered once.

## Considered Options

- **Recognising products from a photo with an image model**: rejected, it is AI.
- **Cosmos (Bluesoft)**: better Brazilian coverage, but needs a token and has a capped free tier. Left out of v1; can become a second lookup source.
- **Decoding on the server** (zbar/ZXing in Ruby): unnecessary for most Barcodes (ADR 0005 adds it for the hard ones), since the browser can do it and the photo never has to be uploaded.

# Receipts come from the tax office, found by the QR code in a photo

The user photographs a supermarket Receipt (NFC-e) and wants its items without typing. The photo is only used for its QR code, which leads to the state tax office's page about that Receipt. The home server downloads that page and reads the items from it. This follows ADR 0003: no AI, nothing paid.

With a real São Paulo Receipt the page opened from the user's home, without a browser and without a captcha, and its items and totals matched the paper.

Receipts curl and fold, and ZXing expects flat paper. When it can't read the code, `Receipt::QrCode::BentPaper` bends a grid until it matches what all QR codes have in common, draws the code flat and lets ZXing read that. It read the real photo that ZXing couldn't.

## Considered Options

- **Reading the printed text (OCR)**: even in clean simulated photos Tesseract got prices and names wrong, a long Receipt doesn't fit one photo, and good OCR is AI.
- **Reading the QR code in the browser**: needs more JavaScript, and has the same trouble with bent paper.
- **Paid services** that answer with the items: rejected, they cost money.

## Consequences

- The page is not an API. When its layout is not understood, or the site asks for a captcha, nothing is saved and the user gets a link to open it. The app does not try to get around a block.
- Only São Paulo has been tried.
- The page has the store's own product code, not the Barcode, and discounts only as one total.
- The server follows an address that came from a picture, so `Receipt::Link` accepts only `.gov.br` sites, redirects included.
- Photos are not stored. A Receipt is saved once, by its Access Key.
- It needs ZXing's command line reader, from the `zxing-cpp-tools` package.

# Barcodes the browser can't read are read on the server, still without AI

ADR 0003 left decoding to the browser. On a shiny pack held to a webcam that is not enough: the bars are about 1.5 px wide and blur into each other, and glare covers part of them. So when the live camera has read nothing for a moment, the browser also sends what the guide shows to the home server, where `BlurredBarcode` looks for the EAN-13 that best explains the blurred picture. The camera accepts it when the reading is clear, or when two pictures in a row agree. Whichever reads first wins; easy Barcodes are still read in the browser.

It is a template match, plain arithmetic, so the no-AI rule stands. The picture goes only to the home server, and is not stored.

## Considered Options

- **More JavaScript in the browser**: no round trip, but a lot of it. The project keeps JavaScript to what only the browser can do.
- **Other readers** (ZBar, other ZXing settings, sharpening or enlarging the picture first): none read any of the real pictures in `test/fixtures/files/barcodes`.
- **Reading the printed digits**: glare and blur hit them just as much, and good OCR is AI.

## Consequences

- It needs `numo-narray-alt`, a native gem, for fast array arithmetic.
- Each picture keeps a CPU core of the home server busy, about 0.3 s on a cloud machine and longer on a slower one, until something is read. A Raspberry Pi would be slower.
- It reads EAN-13 only, which includes UPC-A. EAN-8 is still read by the browser alone.

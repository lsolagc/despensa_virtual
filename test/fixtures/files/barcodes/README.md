# Barcode photos for scanner tests

Synthetic photos, not camera shots: each is a Barcode drawn to the EAN spec,
printed on an off-white label, rotated 7°, lit unevenly, blurred, given sensor
noise and saved as a 1280×960 JPEG, so the decoder has to cope with roughly what
a phone photo gives it.

- `ean13_3017620422003.jpg`: EAN-13 of Nutella 400 g, the same Barcode as
  `open_food_facts/found.json`.
- `ean8_78935761.jpg`: an EAN-8 with a valid check digit; its test stubs Open
  Food Facts as not knowing it.

# Barcode photos for scanner tests

The `ean*` ones are synthetic photos, not camera shots: each is a Barcode drawn to the EAN spec,
printed on an off-white label, rotated 7°, lit unevenly, blurred, given sensor
noise and saved as a 1280×960 JPEG, so the decoder has to cope with roughly what
a phone photo gives it.

- `ean13_3017620422003.jpg`: EAN-13 of Nutella 400 g, the same Barcode as
  `open_food_facts/found.json`.
- `ean8_78935761.jpg`: an EAN-8 with a valid check digit; its test stubs Open
  Food Facts as not knowing it.

Real ones, cut out of what a webcam showed of a snack in a metallised pack. The
Barcode printed on it is 7892840822590 and the bars are 1 to 1.5 px wide:

- `shiny_pack_7892840822590.jpg`: curved, with a stripe of glare.
- `shiny_pack_blurred_7892840822590.jpg`: thin bars merged into grey ones.
- `shiny_pack_glare_7892840822590.jpg`: glare washes out the left half, so it
  can't be read.
- `shiny_pack_sharper_7892840822590.jpg`: little glare, and as sharp as that webcam
  gets.

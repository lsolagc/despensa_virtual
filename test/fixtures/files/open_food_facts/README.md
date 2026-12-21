# Open Food Facts responses for Product Lookup tests

The test network can't reach Open Food Facts, so these are copies of responses
Open Food Facts publishes itself, trimmed to the fields Product Lookup asks for
(`?fields=` makes the API leave the rest out, and omit fields a product lacks).

- `found.json`: the API v2 example for barcode 3017620422003 in
  `docs/api/ref/examples/get_product_by_barcode_spread.yaml` of
  openfoodfacts/openfoodfacts-server. No Portuguese name.
- `found_in_portuguese.json`: the same shape for a Brazilian product, written by
  hand, with the Portuguese name in `product_name_pt`.
- `missing_fields.json`: `tests/integration/expected_test_results/api_v2_product_read/get-existing-product.json`
  from the same repository: no brand and no picture. The empty
  `product_name_pt` mirrors the empty language names the API returns.
- `not_found.json`: `get-unexisting-product.json` from the same folder. The API
  sends it with HTTP status 404.

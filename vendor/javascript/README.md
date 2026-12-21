# Vendored JavaScript

## Barcode scanner

`barcode-detector.js` and `zxing_reader.wasm` are the fallback the Barcode
scanner uses where the browser has no Barcode Detection API (ADR 0003). The npm
package ships several ES modules, so it is bundled into one file the import map
can pin. The `.wasm` is served by the app, because the package would otherwise
fetch it from jsDelivr.

To update, pick the new `barcode-detector` version, then:

```sh
mkdir /tmp/barcode-detector && cd /tmp/barcode-detector
npm init -y && npm install barcode-detector@<version> esbuild
npx esbuild node_modules/barcode-detector/dist/es/ponyfill.js --bundle --format=esm \
  --minify --platform=browser --outfile=barcode-detector.js
cp node_modules/zxing-wasm/dist/reader/zxing_reader.wasm <app>/vendor/javascript/
```

Copy the bundle over `vendor/javascript/barcode-detector.js` keeping its header
comment, and bump the versions in that comment and in `config/importmap.rb`.

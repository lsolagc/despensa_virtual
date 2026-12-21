# Lets Propshaft serve the barcode scanner's WebAssembly with the type browsers
# need to compile it while it downloads.
Mime::Type.register "application/wasm", :wasm

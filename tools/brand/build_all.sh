#!/usr/bin/env bash
# Rebuilds every logo, print, social and icon file, then the Android/iOS icon resources.
# Run from the repo root:  bash tools/brand/build_all.sh
set -euo pipefail
python3 tools/brand/palette.py
python3 tools/brand/logo.py
python3 tools/brand/make_assets.py
(cd tools/brand && node shoot.js)
python3 tools/brand/resize_icons.py
node tools/brand/export_cards.js
(cd tools/brand && npm i --silent) && node tools/brand/make_vector_card.js && python3 tools/brand/make_vector_cmyk.py   # vector CMYK card PDFs for the printer
bash tools/brand/outline_pdfs.sh   # outline fonts in the CMYK vector PDFs (print shops often cannot open embedded CID fonts)
python3 tools/brand/make_print_pdfs.py
python3 tools/brand/make_brand_page.py
dart run flutter_launcher_icons
dart run flutter_native_splash:create

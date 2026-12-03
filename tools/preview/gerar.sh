#!/bin/sh
# Gera as imagens de prévia em docs/previa (precisa: pip install lupa; npm i three@0.160.0; playwright)
set -e
cd "$(dirname "$0")/../.."
python3 tools/preview/cena.py tools/preview/cenas.lua /tmp/cenas.json
node tools/preview/render.js /tmp/cenas.json "${1:-docs/previa}" 4

#!/bin/bash
# Keep the national archive and coordinate-only extraction outside Git.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
curl -fsSL --retry 2 'https://api.os.uk/downloads/v1/products/OpenUPRN/downloads?area=GB&format=CSV&redirect' -o build/uprn.zip
unzip -p build/uprn.zip '*.csv' |
    LC_ALL=C grep -E '^[0-9]+,(469|47[012])[0-9]{3}(\.[0-9]+)?,20[4567][0-9]{3}(\.[0-9]+)?,' |
    cut -d, -f4,5 >build/thame-points.csv
build/geo/bin/python homes.py

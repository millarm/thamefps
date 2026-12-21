#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p build
curl -fsSL 'https://environment.data.gov.uk/spatialdata/lidar-composite-digital-terrain-model-dtm-1m/wcs?service=WCS&version=2.0.1&coverageId=13787b9a-26a4-4775-8523-806d13af58fc__Lidar_Composite_Elevation_DTM_1m&request=GetCoverage&format=image/tiff&subset=E(469000,472300)&subset=N(204700,207100)' -o build/ground.tif
curl -fsSL 'https://environment.data.gov.uk/spatialdata/lidar-composite-digital-surface-model-last-return-dsm-1m/wcs?service=WCS&version=2.0.1&coverageId=9ba4d5ac-d596-445a-9056-dae3ddec0178__Lidar_Composite_Elevation_LZ_DSM_1m&request=GetCoverage&format=image/tiff&subset=E(469000,472300)&subset=N(204700,207100)' -o build/surface.tif
curl -fsSL 'https://environment.data.gov.uk/spatialdata/lidar-composite-digital-surface-model-first-return-dsm-1m/wcs?service=WCS&version=2.0.1&coverageId=df4e3ec3-315e-48aa-aaaf-b5ae74d7b2bb__Lidar_Composite_Elevation_FZ_DSM_1m&request=GetCoverage&format=image/tiff&subset=E(469000,472300)&subset=N(204700,207100)' -o build/first.tif
curl -fsSL 'https://api.os.uk/downloads/v1/products/OpenMapLocal/downloads?area=SP&format=ESRI%C2%AE+Shapefile&redirect' -o build/os.zip
python3 -m venv build/geo
build/geo/bin/pip install numpy rasterio pyproj shapely pyshp scipy 'mapbox-earcut==1.0.3'
build/geo/bin/python survey.py
build/geo/bin/python woodland.py
build/geo/bin/python verges.py
build/geo/bin/python trail.py
bash fetch-homes.sh
bash fetch-grid.sh
build/geo/bin/python roofs.py
build/geo/bin/python gardens.py

#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p build/fringe
curl -fsSL 'https://environment.data.gov.uk/spatialdata/lidar-composite-digital-terrain-model-dtm-1m/wcs?service=WCS&version=2.0.1&coverageId=13787b9a-26a4-4775-8523-806d13af58fc__Lidar_Composite_Elevation_DTM_1m&request=GetCoverage&format=image/tiff&subset=E(468750,472550)&subset=N(204400,207250)' --retry 2 -o build/fringe/ground.tif
curl -fsSL 'https://environment.data.gov.uk/spatialdata/lidar-composite-digital-surface-model-last-return-dsm-1m/wcs?service=WCS&version=2.0.1&coverageId=9ba4d5ac-d596-445a-9056-dae3ddec0178__Lidar_Composite_Elevation_LZ_DSM_1m&request=GetCoverage&format=image/tiff&subset=E(468750,472550)&subset=N(204400,207250)' --retry 2 -o build/fringe/surface.tif
curl -fsSL 'https://environment.data.gov.uk/spatialdata/lidar-composite-digital-surface-model-first-return-dsm-1m/wcs?service=WCS&version=2.0.1&coverageId=df4e3ec3-315e-48aa-aaaf-b5ae74d7b2bb__Lidar_Composite_Elevation_FZ_DSM_1m&request=GetCoverage&format=image/tiff&subset=E(468750,472550)&subset=N(204400,207250)' --retry 2 -o build/fringe/first.tif
build/geo/bin/python -B fringe.py
build/geo/bin/python -B scrub.py

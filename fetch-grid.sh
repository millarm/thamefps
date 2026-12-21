#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p build/registration
name=uk_os_OSTN15_NTv2_OSGBtoETRS.tif
dest="build/registration/$name"
tmp=$(mktemp "$dest.XXXXXX")
trap 'rm -f "$tmp"' EXIT
curl -fsSL "https://cdn.proj.org/$name" -o "$tmp"
echo "5d6ed64d2119952c4c559fa1fccbc594b6520fc3ec3ef2fc10be13202c4384fa  $tmp" | shasum -a 256 -c -
mv "$tmp" "$dest"

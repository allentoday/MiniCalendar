#!/bin/bash
# 从 AppIcon.png 生成 iconset
set -e
cd "$(dirname "$0")"
rm -rf AppIcon.iconset; mkdir AppIcon.iconset
for spec in "16 icon_16x16" "32 icon_16x16@2x" "32 icon_32x32" "64 icon_32x32@2x" "128 icon_128x128" "256 icon_128x128@2x" "256 icon_256x256" "512 icon_256x256@2x" "512 icon_512x512" "1024 icon_512x512@2x"; do
  set -- $spec
  sips -z $1 $1 AppIcon.png --out "AppIcon.iconset/$2.png" >/dev/null
done

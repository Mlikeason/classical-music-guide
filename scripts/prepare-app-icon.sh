#!/bin/sh
set -eu

# Export the user-provided ginkgo artwork without changing its composition.
project_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
/usr/bin/sips --setProperty format png --resampleHeightWidth 1024 1024 \
  "$project_root/ios/AppIconSource/ginkgo-music.jpg" \
  --out "$project_root/ios/ClassicalGuide/Assets.xcassets/AppIcon.appiconset/AppIcon.png"

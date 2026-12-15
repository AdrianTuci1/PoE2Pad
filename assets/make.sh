#!/bin/zsh
# Regenerates the artwork (needs a Mac with Xcode 26 or later). The generated files
# are committed; build.sh does not run this script:
#   AppIcon.icon/Assets      icon layers (icon.swift): glyph and background;
#   Assets.car, AppIcon.icns the icon: from AppIcon.icon for macOS 26 and later, flat for earlier systems;
#   dmg/background.tiff      DMG window background (dmg.swift, 1x and 2x); build.sh lays out the window;
#   ../images/logo.png       icon for the README.
set -e
cd "$(dirname "$0")"
T=$(mktemp -d)
swift icon.swift $T
swift dmg.swift $T
mkdir -p AppIcon.icon/Assets dmg ../images
mv $T/emblem.png $T/bg.png AppIcon.icon/Assets/
sips -z 256 256 $T/flat.png --out ../images/logo.png >/dev/null

mkdir $T/AppIcon.iconset
for s in 16 32 128 256 512; do
  sips -z $s $s $T/flat.png --out $T/AppIcon.iconset/icon_${s}x${s}.png >/dev/null
  sips -z $((s * 2)) $((s * 2)) $T/flat.png --out $T/AppIcon.iconset/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns $T/AppIcon.iconset -o AppIcon.icns
mkdir $T/car
xcrun actool AppIcon.icon --compile $T/car --platform macosx --minimum-deployment-target 13.0 --app-icon AppIcon \
  --output-partial-info-plist $T/car/partial.plist --errors --warnings >/dev/null
cp $T/car/Assets.car Assets.car

tiffutil -cathidpicheck $T/dmg.png $T/dmg@2x.png -out dmg/background.tiff 2>/dev/null
rm -rf $T
echo "done: Assets.car, AppIcon.icns, dmg/background.tiff, ../images/logo.png"

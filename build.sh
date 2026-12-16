#!/bin/zsh
# Builds PoE2Pad for Apple Silicon: build/PoE2Pad.app and dist/PoE2Pad-macos-arm64.dmg. The app (main.swift) bundles
# the library for the game (native/gamepad.m) and installs it into the game.
# The game is not needed for the build: the real libsteam_api, which the library re-exports, is replaced at link time
# by an empty stub with the same name. The version is CFBundleShortVersionString in Info.plist; the build number is
# Unix time (UTC).
#
# Signing. The app and the library are signed with one persistent self-signed certificate "PoE2Pad": the macOS App
# Management permission is tied to the signature and survives updates only with the same certificate (with an ad-hoc
# signature every build is a different program to macOS). Locally the certificate is created on the first build and
# kept in a separate keychain whose password is in ~/.config/poe2pad/sign.pass (this also allows signing over ssh,
# where the login keychain is locked); it is also saved to ~/.config/poe2pad/sign.p12 for GitHub. In CI (CI is set)
# the certificate comes from secrets: SIGN_P12 is sign.p12 in base64, SIGN_P12_PASS is the password from sign.pass.
# Without them the signature is ad-hoc (builds of forks).
#
# ./build.sh install: after the build, install the library into the game (same as the "Install in Game" menu item).
set -e
cd "$(dirname "$0")"
BUILD=${BUILD:-$(date +%s)}
MINOS=13.0  # same as LSMinimumSystemVersion in Info.plist
B=build
APP=$B/PoE2Pad.app
DMG=dist/PoE2Pad-macos-arm64.dmg
rm -rf $B dist
mkdir -p $B/stub $APP/Contents/MacOS $APP/Contents/Resources dist

echo "── 0/4 signing certificate"
ID="PoE2Pad"
KC=""
if [ -n "$CI" ]; then
  if [ -n "$SIGN_P12" ]; then
    T=$(mktemp -d)
    KC="$T/sign.keychain-db"
    P=$(openssl rand -hex 16)
    print -r -- "$SIGN_P12" | base64 -D > "$T/id.p12"
    security create-keychain -p "$P" "$KC"
    security set-keychain-settings "$KC"
    security unlock-keychain -p "$P" "$KC"
    security import "$T/id.p12" -k "$KC" -P "$SIGN_P12_PASS" -T /usr/bin/codesign
    security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$P" "$KC" >/dev/null
    # codesign finds the identity only in a keychain on the user's search list (the runners need it, a local Mac does not)
    security list-keychains -d user -s "$KC" $(security list-keychains -d user | tr -d '"')
    rm -f "$T/id.p12"
  fi
else
  KC="$HOME/Library/Keychains/poe2pad-sign.keychain-db"
  PASSF="$HOME/.config/poe2pad/sign.pass"
  P12="$HOME/.config/poe2pad/sign.p12"
  if [ ! -f "$KC" ]; then  # the keychain is created once
    mkdir -p "${PASSF:h}" && chmod 700 "${PASSF:h}"
    [ -f "$PASSF" ] || { openssl rand -hex 24 > "$PASSF" && chmod 600 "$PASSF"; }
    security create-keychain -p "$(<"$PASSF")" "$KC"
    security set-keychain-settings "$KC"   # no auto-lock
  fi
  P=$(<"$PASSF")
  security unlock-keychain -p "$P" "$KC"
  if [ ! -f "$P12" ]; then  # the certificate is created once; the same file goes into the GitHub secrets
    T=$(mktemp -d)
    cat > "$T/ext.cnf" <<EOF
[req]
distinguished_name = dn
x509_extensions = v3
prompt = no
[dn]
CN = $ID
O = PoE2Pad
[v3]
basicConstraints = CA:FALSE
keyUsage = digitalSignature
extendedKeyUsage = codeSigning
EOF
    openssl req -x509 -newkey rsa:2048 -nodes -keyout "$T/key.pem" -out "$T/cert.pem" -days 7300 -config "$T/ext.cnf" 2>/dev/null
    LEGACY=(); openssl version | grep -q "^OpenSSL 3" && LEGACY=(-legacy)
    openssl pkcs12 -export -out "$P12" -inkey "$T/key.pem" -in "$T/cert.pem" -passout "pass:$P" $LEGACY
    chmod 600 "$P12"
    rm -rf "$T"
  fi
  if ! security find-identity -p codesigning "$KC" | awk -v id="\"$ID\"" '$3 == id {f = 1} END {exit !f}'; then
    security import "$P12" -k "$KC" -P "$P" -T /usr/bin/codesign
    security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$P" "$KC" >/dev/null
  fi
fi
# Sign by certificate hash: the name "PoE2Pad" is also a substring of other certificates' names.
H=""
[ -n "$KC" ] && H=$(security find-identity -p codesigning "$KC" | awk -v id="\"$ID\"" '$3 == id {print $2; exit}')
if [ -n "$H" ]; then SIGN=(--keychain "$KC" --sign "$H"); else SIGN=(--sign -); echo "no certificate: ad-hoc signature" >&2; fi

echo "── 1/4 library for the game"
: > $B/stub/empty.c
clang -arch arm64 -mmacosx-version-min=$MINOS -dynamiclib $B/stub/empty.c -o $B/stub/libsteam_api_orig.dylib \
  -install_name @loader_path/steam_api_orig/libsteam_api.dylib -compatibility_version 1.0.0
# Log translations become sections __TEXT,__l10n_<code> of the library.
L10N=()
mkdir -p $B/l10n
for d in lang/*.lproj; do
  code=$(basename "$d" .lproj)
  if [ ! -s "$d/Localizable.strings" ]; then continue; fi
  plutil -convert binary1 -o "$B/l10n/$code.plist" "$d/Localizable.strings"
  L10N+=(-Wl,-sectcreate,__TEXT,__l10n_$code,$B/l10n/$code.plist)
done
clang -arch arm64 -mmacosx-version-min=$MINOS -dynamiclib -O2 -fobjc-arc native/gamepad.m -o $B/libsteam_api.dylib \
  -framework AppKit -framework Foundation -framework GameController -framework IOKit "${L10N[@]}" \
  -install_name @rpath/libsteam_api.dylib -Wl,-reexport_library,$B/stub/libsteam_api_orig.dylib
codesign --force "${SIGN[@]}" $B/libsteam_api.dylib

echo "── 2/4 app"
swiftc -O -target arm64-apple-macos$MINOS main.swift -o $APP/Contents/MacOS/PoE2Pad -framework AppKit -framework GameController
sed "s/__BUILD__/$BUILD/" Info.plist > $APP/Contents/Info.plist
cp $B/libsteam_api.dylib assets/Assets.car assets/AppIcon.icns $APP/Contents/Resources/
cp -R lang/*.lproj $APP/Contents/Resources/
for f in $APP/Contents/Resources/*.lproj/Localizable.strings; do plutil -lint -s $f; done

echo "── 3/4 signing"
xattr -cr $APP
codesign --force "${SIGN[@]}" $APP
if [ -n "$CI" ] && [ -n "$KC" ]; then security delete-keychain "$KC"; fi  # the temporary CI keychain

# DMG window: the app, a link to Applications and a background with an arrow between them.
echo "── 4/4 DMG"
# The window (size, icon positions, background) is laid out by Finder on the mounted volume, as create-dmg does: Finder
# refers to the background by its file on that very volume, so a layout file made on another volume does not work.
# Locally over ssh this needs the Automation permission for Finder.
S=$B/dmg
# Finder writes the path of this image into the layout (in the reference to the background), so it is built outside the
# project folder, whose path holds the user name.
RWD=/tmp/poe2pad-dmg
rm -rf $RWD && mkdir $RWD
RW=$RWD/PoE2Pad.dmg
mkdir -p $S/.background
cp -R $APP $S/
ln -s /Applications $S/Applications
cp assets/dmg/background.tiff $S/.background/background.tiff
hdiutil create -quiet -volname PoE2Pad -srcfolder $S -fs HFS+ -format UDRW $RW
rm -rf $S
# Finder addresses the volume by name: an older PoE2Pad volume (a mounted DMG) is ejected first, as create-dmg does.
[ -d /Volumes/PoE2Pad ] && hdiutil detach -quiet /Volumes/PoE2Pad
MNT=$(hdiutil attach -noautoopen -noverify $RW | awk -F'\t' '/\/Volumes\// {print $NF}')
[ "$MNT" = /Volumes/PoE2Pad ] || { echo "the DMG volume is mounted at $MNT, not /Volumes/PoE2Pad" >&2; hdiutil detach -quiet "$MNT"; exit 1; }
# Finder learns about a newly mounted volume with a delay (up to a few seconds): wait until it sees the disk.
for i in {1..20}; do osascript -e 'tell application "Finder" to exists disk "PoE2Pad"' | grep -q true && break; sleep 0.5; done
osascript <<EOF
tell application "Finder"
  tell disk "PoE2Pad"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set pathbar visible of container window to false
    set bounds of container window to {200, 120, 860, 552}  -- the frame: the 660 × 400 background plus the 32 pt title bar
    set o to icon view options of container window
    set arrangement of o to not arranged
    set icon size of o to 128
    set text size of o to 13
    set background picture of o to file ".background:background.tiff"
    set position of item "PoE2Pad.app" to {170, 200}
    set position of item "Applications" to {490, 200}
    close
    open
    update without registering applications
    delay 1
    close
  end tell
end tell
EOF
for i in {1..20}; do [ -f "$MNT/.DS_Store" ] && break; sleep 0.5; done  # Finder writes the layout asynchronously
[ -f "$MNT/.DS_Store" ] || { echo "Finder did not write the window layout" >&2; exit 1; }
sync
rm -rf "$MNT/.fseventsd"
hdiutil detach -quiet "$MNT" || { sleep 2; hdiutil detach -quiet -force "$MNT"; }
hdiutil convert -quiet $RW -format UDZO -imagekey zlib-level=9 -o $DMG
rm -rf $RWD
echo "built: $APP, $DMG"

if [ "$1" = install ]; then $APP/Contents/MacOS/PoE2Pad --install; fi

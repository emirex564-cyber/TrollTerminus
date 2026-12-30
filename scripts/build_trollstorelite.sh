#!/bin/bash
# Rebuild the TrollStore Lite fork + root helper and refresh Embedded/TrollStoreLite.app
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
. /home/superbot/env.sh
export PATH=/home/superbot/theos/toolchain/linux/iphone/bin:/home/superbot/theos/bin:/home/superbot/opt/usr/bin:$PATH
export PKG_CONFIG_PATH="$ROOT/scripts/pkgconfig:$PKG_CONFIG_PATH"
cd "$ROOT/TrollStoreLite-Fork"
make -C RootHelper DEBUG=0 TROLLSTORE_LITE=1 >/dev/null
HELPER_ENT="$ROOT/TrollStoreLite-Fork/RootHelper/entitlements.plist"
cp RootHelper/.theos/obj/arm64/trollstorehelper_lite TrollStoreLite/Resources/trollstorehelper
# The theos "Signing" step leaves the obj binary unsigned here: sign it explicitly
# (root helper must carry its platform-application/no-sandbox entitlements on iOS 27).
ldid -S"$HELPER_ENT" TrollStoreLite/Resources/trollstorehelper
chmod 755 TrollStoreLite/Resources/trollstorehelper
make -C TrollStoreLite package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless >/dev/null 2>&1 || true
APP="$ROOT/TrollStoreLite-Fork/TrollStoreLite/.theos/_/var/jb/Applications/TrollStoreLite.app"
rm -rf "$ROOT/Embedded/TrollStoreLite.app"
cp -a "$APP" "$ROOT/Embedded/TrollStoreLite.app"
# make sure both the app and its helper carry signatures + entitlements
ldid -S"$ROOT/TrollStoreLite-Fork/TrollStoreLite/entitlements.plist" "$ROOT/Embedded/TrollStoreLite.app/TrollStoreLite"
ldid -S"$HELPER_ENT" "$ROOT/Embedded/TrollStoreLite.app/trollstorehelper"
chmod 755 "$ROOT/Embedded/TrollStoreLite.app/TrollStoreLite" "$ROOT/Embedded/TrollStoreLite.app/trollstorehelper" "$ROOT/Embedded/TrollStoreLite.app/ldid"
# iOS 27 SPTM: a main executable with flags=0 (ldid default) and no team id
# is refused at exec; mark the two executables ad hoc in their CodeDirectory.
python3 "$ROOT/scripts/csadhoc.py" "$ROOT/Embedded/TrollStoreLite.app/TrollStoreLite" "$ROOT/Embedded/TrollStoreLite.app/trollstorehelper"
cp "$ROOT/Embedded/TrollStoreLite.app/AppIcon60x60@2x.png" "$ROOT/Embedded/TrollStoreLiteIcon.png"
echo "Embedded TrollStoreLite.app refreshed (helper signed with entitlements)"

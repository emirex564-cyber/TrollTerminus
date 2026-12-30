#!/bin/bash
# TrollStore Lite (fork) + root helper yeniden derleme + Embedded/TrollStoreLite.app guncelleme
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
. /home/superbot/env.sh
export PATH=/home/superbot/theos/toolchain/linux/iphone/bin:/home/superbot/theos/bin:/home/superbot/opt/usr/bin:$PATH
export PKG_CONFIG_PATH="$ROOT/scripts/pkgconfig:$PKG_CONFIG_PATH"
cd "$ROOT/TrollStoreLite-Fork"
make -C RootHelper DEBUG=0 TROLLSTORE_LITE=1
cp RootHelper/.theos/obj/arm64/trollstorehelper_lite TrollStoreLite/Resources/trollstorehelper
make -C TrollStoreLite package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=rootless || true
APP="$ROOT/TrollStoreLite-Fork/TrollStoreLite/.theos/_/var/jb/Applications/TrollStoreLite.app"
rm -rf "$ROOT/Embedded/TrollStoreLite.app"
cp -a "$APP" "$ROOT/Embedded/TrollStoreLite.app"
cp "$ROOT/Embedded/TrollStoreLite.app/AppIcon60x60@2x.png" "$ROOT/Embedded/TrollStoreLiteIcon.png"
echo "Embedded TrollStoreLite.app guncellendi"

#!/bin/bash
# TrollTerminus fast cloud build -> dist/TrollTerminus-unsigned.ipa
set -e
. /home/superbot/env.sh
export PATH=/home/superbot/work/bin:/home/superbot/theos/bin:/home/superbot/theos/toolchain/linux/iphone/bin:/home/superbot/opt/usr/bin:$PATH
cd "$(dirname "$0")/.."
python3 scripts/build_cloud.py

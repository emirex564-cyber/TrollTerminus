# TrollTerminus

**TrollTerminus Installer (TrollStore Lite)** — a Terminus kernel R/W + PPL bypass based installer for **iPhone 11 · iOS 27.2.1 (24B156)** that installs and manages a patched **TrollStore Lite** fork.

Built on Zenmine / Dopamine, rebranded as TrollTerminus, with a fused TrollStore Lite fork.

## Features

- **Install TrollStore button**: runs the Terminus exploit, builds the bootstrap and installs TrollStore Lite.
- **Select Store**: Sileo/Zebra are gone; the only store is **TrollStore Lite**.
- **TrollStore Lite app** is installed to `/var/jb/Applications/TrollStoreLite.app`, registered with `uicache` (System), and cannot be deleted.
- **TrollStore Lite fork** (source in `TrollStoreLite-Fork/`):
  - embedded `ldid`, ad-hoc signing with `jb.pmap_cs.custom_trust = PMAP_CS_APP_STORE` → matches the iOS 27 `pmap_cs` trust model for both the app and its root helper;
  - **Entitlement Manager**: view / add / remove custom entitlements per app, "Apply & Re-sign Now" re-signs the installed binary and refreshes its registry entry;
  - **Install (System)** / **Install as User** install options;
  - installs any IPA (custom container install + LaunchServices registration).
- **TrollStore pane** on the main screen: Open TrollStore Lite, Reinstall TrollStore Lite, Refresh Icons (`uicache`), Respring, and a live install log.
- **Troll face** icon/brand, green theme. No Dopamine/Zenmine branding left.
- **English only**: the app ships only `en.lproj` and every UI string is English.
- Profile: `iPhone12,1-24B156.json` + kernelcache/sptm/txm (24B156), check with `scripts/verify_profiles.py`.

## What changed in v1.3.1

- **TrollStore Lite now actually appears on the Home Screen** — ported the exact iOS 27 app-registration fixes from [EliasGabr/Dopamine-iPhone11](https://github.com/EliasGabr/Dopamine-iPhone11) (the way Sileo is installed there):
  - `finalizeBootstrap` restarts `lsd` (`killall -9 lsd` + 1 s) before anything else; lsd was started before the jailbreak and does not carry the rootless hooks (embedded-registration gate) until it respawns (upstream commit `eca15e0`);
  - after the install, `uicache -a` is retried up to 3 times (500 ms apart) and `installTrollStoreLite` restarts lsd first + runs the same retry loop;
  - `BaseBin/rootlesshooks/lsd.x` + `uicache.x` synced with upstream (commit `bd1c39c`): `-[_LSDModifyClient clientIsEntitledForEmbeddedRegistrationOperations]` is forced to `YES`, and the uicache hook now flattens `_LSBundlePlugins` into the containerized registration dictionary array with an `LSOperationRequestContext` for uid 501;
  - `BaseBin/basebin.tar` / `basebin.tc` rebuilt with the fixed `rootlesshooks.dylib` (trust cache regenerated for all 28 entries).

## What changed in v1.2

- **Settings screen removed.** Its tile is replaced by a **TrollStore** pane (status, open/reinstall/refresh/respring, install log).
- **All jailbreak wording replaced**: button `Install TrollStore`, state `Installed TrollStore`, log lines `Preparing TrollStore Environment`, etc.
- **"Set Password" prompt is gone.** `prep_bootstrap.sh` is patched on the fly and shows a TrollStore prompt instead:
  *Installing TrollStore Lite — TrollStore Lite is being installed to /var/jb/Applications and will appear on your Home Screen.*
- **TrollStore Lite install fixed and hardened**:
  - copies `TrollStoreLite.app` to `/var/jb/Applications`, fixes ownership/permissions;
  - registers with `uicache -p <path>`, `uicache -a`, and `uicache -a -f`;
  - verifies registration through `LSApplicationProxy`; if still missing, installs a container copy (`/var/containers/Bundle/Application/TrollStoreLite-*/TrollStoreLite.app` + `_TrollStoreLite` marker) and registers that;
  - re-runs on every app launch while installed and writes a log to `Documents/trollstore-install.log`, shown in the TrollStore pane.
- **TrollStore Lite patched**:
  - root helper is now signed with its entitlements (previous build shipped an unsigned helper);
  - TrollStore Lite app + helper now carry `jb.pmap_cs.custom_trust = PMAP_CS_APP_STORE` so they run under the iOS 27 trust model;
  - `trollStoreAppPath()` resolves `/var/jb/Applications/TrollStoreLite.app` directly (the old `MCMAppContainer` lookup returned nothing for a rootless system app, which broke the bundled `ldid` path);
  - fixed **Install as User**: the helper now accepts the leading `user` modifier (before, "Install as User" silently did nothing).
- **Launchd hook**: if the boomerang handshake times out, the app probes the jbserver (`jbclient_dopamine_is_jailbroken`) and continues when the hook is actually alive, instead of failing/retrying blindly.
- **English-only app and repository.**

## Build (cloud Linux)

```bash
bash scripts/build.sh                 # incremental build -> dist/TrollTerminus-unsigned.ipa
bash scripts/build_trollstorelite.sh   # rebuild the TrollStore Lite fork -> Embedded/TrollStoreLite.app
```

`scripts/build_trollstorelite.sh` also signs the root helper with `RootHelper/entitlements.plist` using the toolchain `ldid`.

## Install (device)

1. Sign `TrollTerminus-unsigned.ipa` with LCSign, remove the old Zenmine/TrollTerminus app and install it.
2. Open the app → **Install TrollStore** → on **Select Store** pick **TrollStore Lite** → Continue.
3. On the TrollStore prompt tap **Install TrollStore**; when it finishes, TrollStore Lite is on the Home Screen in `/var/jb/Applications`.
4. Open TrollStore Lite and install any IPA (Install as System or Install as User). Entitlement Manager is in the app menu.

## Install (TrollStore Lite)

- `Install (System)` → registers the app as System.
- `Install as User` → registers the app as User (same layout as official TrollStore: `/var/containers/Bundle/Application/<container>`, marker `_TrollStoreLite`).
- App menu → **Entitlement Manager** → add custom entitlements, **Apply & Re-sign Now**, then respring.

## Repository layout

- `Application/Dopamine/` — the installer app (Dopamine fork, rebranded, English only)
- `TrollStoreLite-Fork/` — TrollStore Lite fork (app + root helper + patches)
- `Embedded/TrollStoreLite.app` — prebuilt TrollStore Lite embedded into the installer bundles
- `BaseBin/` — basebin (jbctl, libjailbreak, launchdhook, ...)
- `scripts/` — build scripts and profile verifier
- `dist/` — built IPA

## Credits

- opa334 — Dopamine, TrollStore, opainject
- xz4dra — Zenmine
- EliasGabr — Dopamine-iPhone11 (Terminus support)
- Évelyne — ElleKit
- Terminus / momentarius — iOS 27 kernel R/W & PPL bypass
- Procursus — bootstrap

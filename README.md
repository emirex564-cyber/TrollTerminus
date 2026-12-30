# TrollTerminus

**TrollTerminus Installer (TrollStore Lite)** — a Terminus kernel R/W + PPL bypass based installer for **iPhone 11 · iOS 27.2.1 (24B156)** that installs and manages a patched **TrollStore Lite** fork.

Built on Zenmine / Dopamine, rebranded as TrollTerminus, with a fused TrollStore Lite fork.

## Features

- **Install TrollStore button**: runs the Terminus exploit, builds the bootstrap and installs TrollStore Lite.
- **Select Store**: Sileo/Zebra are gone; the only store is **TrollStore Lite**.
- **TrollStore Lite app** is installed to `/var/jb/Applications/TrollStoreLite.app`, registered with `uicache` (System), and cannot be deleted.
- **TrollStore Lite fork** (source in `TrollStoreLite-Fork/`):
  - embedded `ldid`, ad-hoc signing (CS_ADHOC CodeDirectory flag, no non-platform entitlement) → launches on iOS 27.2.1;
  - **Entitlement Manager**: view / add / remove custom entitlements per app, "Apply & Re-sign Now" re-signs the installed binary and refreshes its registry entry;
  - **Install (System)** / **Install as User** install options;
  - installs any IPA (custom container install + LaunchServices registration).
- **TrollStore pane** on the main screen: Open TrollStore Lite, Reinstall TrollStore Lite, Refresh Icons (`uicache`), Respring, and a live install log.
- **Troll face** icon/brand, green theme. No Dopamine/Zenmine branding left.
- **English only**: the app ships only `en.lproj` and every UI string is English.
- Profile: `iPhone12,1-24B156.json` + kernelcache/sptm/txm (24B156), check with `scripts/verify_profiles.py`.

## What changed in v1.4.0

- **iOS 27 trust cache fix (same treatment Dopamine gives Sileo)**: every install / reinstall of TrollStore Lite now walks the bundle and adds each Mach-O cdhash to the jailbreak trust cache (`trustcache TrollStoreLite.app => N cdhash(es) added, ret=0` plus a `verify => 0 untrusted left` line in the TrollStore install log). `trollstorehelper` does the same for every app it signs / re-signs (`jbctl trustcache add <cdhash>` via ChOma), so freshly installed or re-signed apps start on the first tap instead of waiting for a spawn hook.
- **No stale copies**: `installTrollStoreLite` deletes old `/var/containers/Bundle/Application/TrollStoreLite-*` fallback copies before installing. If LaunchServices still resolves the icon to another path, the new build is mirrored there (stamped + trustcached) and re-registered, so a Reinstall can never leave the Home Screen icon pointing at old bits.
- **Launch can no longer be blocked by removed private frameworks**: the app no longer links `MobileIcons`, `MobileContainerManager` or `CoreTelephony`. `LICreateIconForImage`, `MCMAppContainer` and the CTServer connection are resolved at runtime (`dlsym` / `NSClassFromString`); if iOS 27 dropped any of them the app skips those paths instead of failing to load.
- **TrollStore Lite UI rewritten for iOS 27** (all UIKit, no nibs, no Preferences):
  - **Apps tab**: inset-grouped list with header, live search, custom cell (icon · name · bundle id · version · SYSTEM/USER pill), context menu, leading/trailing swipe actions and a push **App detail screen** (header card, info rows, actions, entitlement preview);
  - **Settings tab**: rebuilt inset-grouped screen (Maintenance · Installation · URL Scheme · About) with matching header;
  - **Root tab bar** gets the iOS 15+ scroll-edge appearance and tab bar appearance; every screen is exception-guarded with a fallback view.
- **Crash-proof launch diagnostics**: `main()` opens `/var/mobile/Library/Preferences/tslite-launch.log` and `/tmp/tslite-launch.log` with O_APPEND before anything else, installs `NSSetUncaughtExceptionHandler` + `SA_SIGINFO` handlers for SIGSEGV/SIGBUS/SIGABRT/SIGILL/SIGTRAP/SIGFPE/SIGSYS (signal number, fault address, backtrace), and logs version, pid, uid, iOS version, device and bundle path. The app list loads asynchronously after the first frame instead of inside `init`.
- Version: installer **1.4.0 (10)**, bundled TrollStore Lite **2.1.2**.

## What changed in v1.3.4

- **Repacked with explicit directory entries (Info-ZIP `zip -r`)** — every folder (`Payload/`, `Payload/TrollTerminus.app/`, `Frameworks/`, …) is now its own entry in the archive, exactly like an Xcode-exported IPA. This fixes **eSign refusing the IPA with "Unzip Failed"**: eSign's unzipper (SSZipArchive) needs those directory entries, which Python's `zipfile` never wrote.
- `scripts/build_cloud.py` now packages with `zip -r -6` instead of Python `zipfile`. The archive has 171 entries (150 files + 21 folders) and passes Info-ZIP `unzip -t` and minizip with 0 errors.

## What changed in v1.3.3

- **Dropped the `jb.pmap_cs.custom_trust` entitlement everywhere** (app, root helper, installed-app entitlement stamp, Entitlement Manager preset). On iOS 27 AMFI SIGKILLs ad-hoc apps carrying that non-platform entitlement before `main()` runs (measured on iPhone 11 / iOS 27: with the stamp → `Killed: 9`, without it → runs). With CS_ADHOC still set, the app binary now passes the exec gate cleanly.
- **Native UIKit Settings tab** — the TrollStore Lite Settings screen was rebuilt as a plain grouped UITableView (Respring · Refresh App Registrations · Rebuild Icon Cache · Transfer Apps · URL Scheme switch · install confirmation · Installation/Uninstallation Method). `Preferences.framework` is no longer linked at all. This mirrors the iOS 27 fix already applied to the TrollTerminus settings screen.
- **iOS 26+ LaunchServices registration** — `uicache` now calls `registerContainerizedApplicationWithInfoDictionaries:operationUUID:requestContext:saveObserver:registrationError:` (the iOS 26+ replacement for the stubbed `registerApplicationDictionary:`) and the root helper carries the three entitlements it is gated behind.
- **Launch hardening**: private `UIImage _applicationIconImageForBundleIdentifier:format:scale:` call is now optional (respondsToSelector + @try), app-info loading is exception guarded, and `ldid` / `TrollStoreLite.app` path lookups prefer hardcoded rootless paths instead of relying on `JBROOT_PATH`.
- **Launch probe log**: TrollStore Lite appends `main() entered` / scene / Apps tab / Settings tab checkpoints to `/var/mobile/Library/Preferences/tslite-launch.log`; the TrollStore pane in TrollTerminus now appends this log below the install log, so if it still fails the exact step is visible.

## What changed in v1.3.2

- **TrollStore Lite opens on iOS 27.2.1** — the app binary and the root helper were signed by `ldid` with CodeDirectory flags = 0 and no team identifier. On SPTM/TXM devices iOS 27 refuses to exec such a main executable (the same reason Sileo 2.5.1 would not start in Dopamine-iPhone11). Both executables now carry **CS_ADHOC (0x2)** in their CodeDirectory:
  - `scripts/csadhoc.py` patches the Mach-O signature during the build (embedded app + `trollstorelite.deb`);
  - `DOBootstrapper` re-applies the same patch to the installed `/var/jb/Applications/TrollStoreLite.app` on every install/refresh and logs `CS_ADHOC patch => app=1 helper=1`.
- **Info.plist**: `UIRequiredDeviceCapabilities` changed from `armv7` to `arm64` (the legacy 32-bit capability is no longer satisfied on iOS 27), `MinimumOSVersion` = 14.0.
- **Supported version** row on the main card now lists only **iOS 27.2.1 • iPhone 11**.
- **Remove TrollStore**: new button in the TrollStore Lite pane (with confirmation) removes the app and any user-bundle fallback copy, then refreshes icons with `uicache`.
- **No more `/var/jb/Applications` wording in the UI**: store picker message, hint, settings footer, install prompt and panel detail no longer print the path.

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

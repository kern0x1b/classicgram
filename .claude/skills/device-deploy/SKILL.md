---
name: device-deploy
description: Use when building for the iPhone 4S or iPad 2, copying a binary to either device over SSH, resigning it, stopping/starting the app, taking a device screenshot, or driving the telegramdev:// debug harness. Covers the inode/signature trap, the SIGTERM-before-SIGKILL rule, and what must never be done to a device.
---

# Device deploy

Two real jailbroken devices: iPhone 4S (iOS 6.1.3, armv7) and iPad 2. Bundle id
`com.kern0x1b.telegram`, executable `Telegram`, URL scheme `telegramdev://`.

## Never do these to a device

- **Never respring.** No `killall SpringBoard`, no `uicache` with `-r`, no `killall backboardd` —
  a backboardd kill is a respring in all but name. A respring locks the screen and forces the user
  to type their passcode by hand; this has already happened once from an agent running
  `killall backboardd`.
- **Never `rm` an installed app file without a verified backup.** On 2026-11-23 a deploy removed the
  owner's baseline binary after its backup commands failed silently, and nothing could restore it.
  Replace app files only with `tools/device/swap_app_files.lua`; it downloads the installed file twice
  to temporary names, compares the bytes, stages the new file and checks its size before any `rm`,
  and restores every replaced file from its backup when a replacement or size check fails. Manual
  `scp`/`rm` of app files is forbidden. Keep the backup folder until a separate check confirms the
  installed files.
- **Never `killall -9 Telegram`.** TDLib flushes its binlog on the way out. A hard kill mid-write
  can corrupt the binlog; TDLib then starts a clean session, which on-device means the user is
  logged out and has to re-authenticate. This happened once, on the iPad, during an ordinary
  deploy loop. Always:
  ```
  killall Telegram   # SIGTERM
  sleep 3
  killall -9 Telegram   # only if it is still alive after the sleep
  ```
- **Never overwrite the binary in place.** The kernel caches a Mach-O's code signature and
  entitlements against the file's *vnode*. `scp` over the same path keeps the same inode, so the
  device goes on enforcing the OLD signature — measured on the iPad: same bytes, same path,
  opposite entitlement behavior depending only on whether the inode changed. The verified swap
  script does `rm` before `mv` and then `chown`/`chmod`, so every replacement lands on a fresh
  inode; never run those commands by hand or re-sign a binary on the phone. Re-sign the local
  build before the swap:
  ```
  ldid -S<entitlements file> build/harness/Telegram.app/Telegram
  ```
- **Never delete the whole `.app` bundle.** Deleting `Telegram.app` unregisters it with
  SpringBoard; the debug URL scheme then launches nothing until the shell restarts, which locks
  the device and forces a passcode re-entry. Replace the binary only. Delete the whole bundle
  only when resources (not just code) actually changed, and say so up front since it costs a
  respring-equivalent lock.
- **Never leave a branch build on a device when you finish.** The user judges the state of the
  project by what's on the devices. After testing your own build, rebuild the integration branch
  and deploy that, or say explicitly in your report which branch is left on which device.
- **End of session: lock the devices.** Stop the app (SIGTERM, as above), and leave both devices
  locked — do not leave one sitting unlocked on a screen.

## SSH access

DHCP-assigned IP, changes between sessions. Find it by scanning the local subnet for an open port
22 (`arp -a`, then `nc -z -w1 <ip> 22` per candidate) rather than asking the user, unless the scan
is genuinely ambiguous between two devices. Device addresses and the root password are not in this repository. They are in `device.iphone.env` at the root of the revenant checkout (`REVENANT_PATH`); that file is git-ignored there (`device.*.env`) and holds the keys `DEVICE_HOST`, `DEVICE_PORT`, `DEVICE_UDID` and `DEVICE_PASSWORD`. Never commit those values or print them: load the file into the shell and export `TG_DEVICE` (from `DEVICE_HOST`) and `TG_DEVICE_PASSWORD` (from `DEVICE_PASSWORD`) before running anything below.

The device's OpenSSH predates modern clients' default algorithm set — a bare `ssh` fails with
"no matching host key type found. Their offer: ssh-rsa,ssh-dss" unless legacy algorithms are
re-enabled explicitly, one `-o` per algorithm family (a single comma-joined `+=` value fails with
"Bad key types"):

```
sshpass -p "$TG_DEVICE_PASSWORD" ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 \
  -o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa \
  -o KexAlgorithms=+diffie-hellman-group1-sha1,diffie-hellman-group14-sha1 \
  -o Ciphers=+aes128-cbc,3des-cbc \
  root@<device-ip> "command"
```

Write this command inline every time rather than caching it in a shell variable — zsh does not
word-split an unquoted `$VAR`, so a cached SSH command string reused via `$SSH "cmd"` breaks with
"file name too long". See the `shell-macos` skill.

The device busybox shell is missing most normal Unix tools: no `wc`, `head`, `ps`, `md5`,
`syslog`, `strings`. Only `ls`, `cat`, `find`, `grep`, `rm`, `date` are confirmed present. Don't
pipe through the missing ones — use `ls -t` and read output directly instead of `| head`, do
`md5`/`wc`-equivalent work locally after `scp`ing the file back.

## Deploy procedure

1. `"$REVENANT_PATH/xmakew" build -P . -y Telegram-harness` builds the armv7 bundle with the debug harness to
   `build/harness/Telegram.app`, signed with `src/Resources/entitlements.plist`. For the
   production package on a device whose installed app is `com.kern0x1b.telegram`,
   `"$REVENANT_PATH/xmakew" device -P . -y install` installs the `.deb` and refuses an app with another identifier. See the
   `build-and-verify` skill for what a finished build has already checked.
2. `ldid -S/tmp/entitlements.plist build/harness/Telegram.app/Telegram` - resign with an
   entitlements file whose `application-identifier` and `keychain-access-groups` name the bundle
   identifier installed on *that* device; the two devices differ. `ldid` rewrites the binary in
   place, so a size mismatch against the local pre-sign copy proves nothing about whether resigning
   worked.
3. Replace app files only through `tools/device/swap_app_files.lua`, as
   `$REVENANT_PATH/xmakew l -P . tools/device/swap_app_files.lua --backup-dir=<folder on Mac> <remote>=<local> ...`.
   Claim the phone first as the device-session skill says; the script checks the claim, downloads each
   installed file twice to the backup folder and compares the bytes, stages each new file in the
   holder's scratch folder and checks its size, and only then removes and replaces each file with a
   fresh inode (`rm && mv && chown root:admin && chmod 755`). A failed replacement restores the
   backup. Manual `scp`/`rm` of files inside `/Applications/<Name>.app/` is forbidden. The bundle's
   `Frameworks/` folder - `libtdjson.dylib`, `libc++.1.dylib`, `libc++abi.1.dylib` - needs the same
   treatment whenever those libraries change: the executable loads the C++ runtime from there, not
   from the system. Keep the backup folder the script prints; delete it only after a separate check.
   For your own intermediate builds pass `--intermediate --drop-backup`: the marker is written only
   after a verified swap, and a drop removes only that run's backups and the marker, leaving the
   folder in place if anything else is inside. The script cannot tell an owner backup from an
   intermediate one: the owner's backup survives only because it was made without `--intermediate`.
   `--drop-backup` without `--intermediate` raises.
4. Stop and relaunch: `killall Telegram; sleep 3; killall -9 Telegram` (only if still alive), then
   relaunch via `uiopen telegramdev://` over SSH, or by tapping the icon.

## The telegramdev:// debug harness

Implemented in `src/App/AppDelegate.m`. All commands take effect on the topmost view controller of
the currently selected tab, or inside the topmost presented modal if one is up.

| URL | Effect |
|---|---|
| `telegramdev://touch/X/Y` | Synthesizes a tap via `hitTest:` + `sendActionsForControlEvents:`. Only reaches actual `UIControl` subclasses — buttons, bar items, switches. Silently no-ops on a plain `UITableViewCell` row (not a `UIControl`). |
| `telegramdev://tap/N` or `tap/S/R` | The correct way to select a table row; drives `didSelectRowAtIndexPath:` directly. Bare `tap/N` means row N of section 0. |
| `telegramdev://tab/N` | Switches the tab bar to index N and pops that tab's nav stack to root first. |
| `telegramdev://stickers` | Opens the Sticker sets screen (`TGStickersViewController` with `TGStickersPageRoot`) in the Settings tab's navigation stack, leaving that tab active. Safe next to rows with irreversible actions. Logs `PERF open stickers screen` before the push and the time to the first frame through `TGMarkOpenFrame`. |
| `telegramdev://hold/X/Y/MS` | Like `touch/` but holds for MS milliseconds (press-and-hold controls, e.g. the mic button). |
| `telegramdev://type/TEXT` | Types into whichever text field/view is first responder. |
| `telegramdev://clearpositions` | Removes the account's saved chat scroll positions (`TGChatScrollPositions`) and writes what it removed to `positions.txt` in Caches. A chat with unread messages opens at its first unread message whatever is saved, so this changes only chats with nothing unread. Passcode-locked like the other commands. |
| `telegramdev://scroll/N` | Sets a scroll view's content offset directly to pixel `N`, clamped to `[-contentInset.top, contentSize.height - bounds.height + contentInset.bottom]`. **This is a raw pixel offset, not a row index**, and the reachable range shifts as more history loads — do not treat two `scroll/N` calls minutes apart as scrolling to the "same" place. |
| `telegramdev://screenshot` | Writes to the app's own cache dir, in-process — window-only, will not include the status bar. |

Coordinates for `touch`/`hold` are in **points**, not raw screenshot pixels — the iPhone 4S
screenshot is 640×960 (retina 2x), so divide screenshot pixel coordinates by 2 before passing them
to `touch/X/Y`.

Always `sleep 1`–`sleep 2` between a tap/scroll and the next screenshot — transitions and
keyboard show/hide are animated, and a screenshot taken mid-transition reads as "nothing
happened" when something did.

## Full-screen screenshots

The in-process `telegramdev://screenshot` handler is window-only. For a screenshot that includes
the status bar, use the standalone `UIGetScreenImage()`-based binary at `/tmp/screenshot` on the
device (built by `"$REVENANT_PATH/xmakew" build -P . -y screenshot` from `tools/device/screenshot.m` and pushed once; survives until an actual reboot since it's just a
file under `/tmp`) — `/tmp/screenshot /tmp/out.png` over SSH, then `scp` the PNG back. See the
`look-verify` skill for how to inspect the result honestly, and always zoom with nearest-neighbor,
never a smoothed resize.

## Debugging on-device

- Crash logs: `/var/mobile/Library/Logs/CrashReporter/<ProcessName>_<timestamp>_<device>.plist` —
  `cat` the file directly; the human-readable Apple crash text is inside the `description` string
  key, no plist parsing needed. `ls -t` the directory for the newest one.
- Symbolicate against the **exact binary that was deployed at crash time**:
  `atos -arch armv7 -o build/harness/Telegram.app/Telegram -l <loadBase> <addr1> <addr2> ...`.
  `loadBase` and each frame's absolute address are printed directly in the crash log's backtrace
  lines. A rebuild since the crash — even a no-op recompile — changes code layout and silently
  produces wrong-but-plausible symbol names; confirm the crash log postdates the last deploy, or
  reproduce fresh against the currently-deployed binary.
- No `syslog`/ASL access (`/var/log/asl/` is empty on this setup) — `NSLog` output is
  unrecoverable. For live inspection, write debug lines to a plain file (e.g. `/tmp/debug.log` via
  `NSFileHandle`) inside the suspect method, rebuild, redeploy, trigger the path, `cat` the file
  over SSH, then remove the debug write — it is scaffolding, never a permanent log.
- If a fix seems to have no effect, `touch <file>.m` and confirm the build log actually recompiled
  it (`make` can otherwise reuse a stale object file) before concluding the fix is wrong.

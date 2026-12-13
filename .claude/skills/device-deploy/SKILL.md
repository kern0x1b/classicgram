---
name: device-deploy
description: Use when building for the iPhone 4S or iPad 2, copying a binary to either device over SSH, stopping or starting the app, taking a device screenshot, or driving the telegramdev:// debug harness.
---

# Device deploy

Two jailbroken devices: iPhone 4S (iOS 6.1.3, armv7) and iPad 2. Bundle id `com.kern0x1b.telegram`, executable
`Telegram`, URL scheme `telegramdev://`. Both are attached to the Mac by USB. Their UDIDs, tunnel ports and root
passwords are in `device.iphone.env` and `device.ipad.env` at the root of the revenant checkout (git-ignored). Copy the
one you need to `device.env` in your worktree (git-ignored, `chmod 600`); revenant's device module starts the USB tunnel
(`iproxy <port> 22 -u <UDID>`, Homebrew `libimobiledevice`) by itself. Never print or commit them.

## The two devices differ

The iPhone 4S is the test phone: the owner allows installing and breaking on it without asking. On the 4S, a respring
over SSH (`killall -HUP SpringBoard`), a package's own `uicache`, and installing, upgrading and removing our packages
with `apt-get` or `dpkg` (`dpkg -r` included) are allowed. The owner's photos, messages and other apps stay untouched
there too, and no old app copies are kept. The iPad 2 is not a test device: nothing is installed on it without the
owner's yes, and every rule below applies to it in full.

## Never

- Never respring the iPad 2: no `killall SpringBoard`, `uicache -r` or `killall backboardd`. A respring locks the screen and
  forces a passcode by hand.
- Never `rm` an installed app file without a verified backup. Replace files only with `tools/device/swap_app_files.lua`;
  manual `scp` or `rm` inside `/Applications/<Name>.app/` is forbidden.
- Never overwrite the binary in place. The kernel caches the signature against the file's inode, so `scp` over the same
  path keeps the old signature. The swap script replaces with `rm`, `mv`, `chown`, `chmod`, giving a fresh inode.
- Never kill hard first. TDLib flushes its binlog on exit; a `-9` mid-write logs the user out:
  ```
  killall Telegram
  sleep 3
  kill -9 <pid>        # only the same pid, and only if still alive
  ```
  SIGTERM ends the app, but telegramd relaunches it within seconds, so "still running" after `killall` may be a restart. Compare the
  app's pid before and after (`launchctl list | grep UIKitApplication:com.kern0x1b.telegram`, pid in the first column): a changed pid
  is a restart, and only the same pid surviving more than 30 s after SIGTERM is a survivor to escalate.
- Never delete the whole `.app` by hand: SpringBoard unregisters it and the debug URL then launches nothing. Replace the
  binary. Delete the bundle only when resources changed, and say so first. Removing the package with `dpkg -r` on the 4S
  is a test of the package, not a hand deletion.
- Never leave a branch build on a device. Deploy the integration branch, or say in the report which branch is on which device.
- End of session: stop the app and leave both devices locked.

## Deploy

1. `"$REVENANT_PATH/xmakew" build -P . -y Telegram-harness` builds `build/harness/Telegram.app`, signed with
   `src/Resources/entitlements.plist`. A production `.deb`: `"$REVENANT_PATH/xmakew" device -P . -y install`, which
   refuses another bundle id.
2. Resign for that device (the two differ): `ldid -S<entitlements> build/harness/Telegram.app/Telegram`, with the
   `application-identifier` and `keychain-access-groups` of the bundle installed on it.
3. Replace app files: `"$REVENANT_PATH/xmakew" l -P . tools/device/swap_app_files.lua --backup-dir=<folder> <remote>=<local>...`.
   Claim the phone first: `REVENANT_DEVICE_HOLDER=<your name> "$REVENANT_PATH/xmakew" device -P . claim`, and
   `release` when done. Keep the backup folder the script prints. For your own
   intermediate builds add `--intermediate --drop-backup`; `--drop-backup` alone raises. The bundle's `Frameworks/`
   (`libtdjson.dylib`, `libc++.1.dylib`, `libc++abi.1.dylib`) needs the same swap when they change.
4. Stop and relaunch with the kill sequence above, then `uiopen telegramdev://...` over SSH or tap the icon.

## Space on `/`

The system partition `/` is small on iOS 6. Heavy files live on the data partition under revenant's data path,
`/private/var/revenant/` (revenant #276). `/` keeps only symlinks and plists: the `/Applications/<Name>.app` link or
plist, the LaunchDaemons plist, the MobileSubstrate filter and the small control files. Until the pin moves to #276
the heavy files still sit on `/`, so the check below fails on an install that puts them there.

- Every install or swap reports free space on `/` before and after (`df -k /`, from `tools/device/root_space.lua`).
  The swap raises and restores the replaced files when `/` loses more than the threshold, 1 MB: about a hundred times
  what must stay, and far below the 15 to 35 MB a heavy file on `/` would cost. Change the threshold in
  `root_space.lua` with its reason, never at a call site.
- `tools/device/root_cleanup.lua` is a dry run. It lists the live paths from our packages, the leftover
  `Telegram*.app` copies in `/Applications` (the only thing `--delete` removes, with the phone claimed), the files
  inside `/Applications/Telegram.app` that `dpkg -S` says no package owns (never removed by the script), and our
  staging folders and telegramd logs on `/var` (never removed by the script). Run `--delete` only with the owner's yes.
- The swap's staging, `/tmp` and the logs are on `/var`, so they do not count against `/`. Backups are on the Mac.

## SSH

Go through the USB tunnel, never a Wi-Fi address: over Wi-Fi a login with the right password fails at random.
`idevice_id -l` lists the attached UDIDs. `tools/device/drive.lua` takes `TG_DEVICE=127.0.0.1`,
`TG_DEVICE_PORT` and `TG_DEVICE_PASSWORD` from the same file. The device's OpenSSH needs legacy algorithms, and password login must be
asked for first, or ssh offers the Mac's keys and runs out of tries. Write the full command inline every time (zsh
does not word-split a cached variable):

```
sshpass -p "$DEVICE_PASSWORD" ssh -p "$DEVICE_PORT" -o StrictHostKeyChecking=no -o ConnectTimeout=5 \
  -o PreferredAuthentications=password,keyboard-interactive -o NumberOfPasswordPrompts=1 \
  -o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa \
  -o KexAlgorithms=+diffie-hellman-group1-sha1,diffie-hellman-group14-sha1 \
  -o Ciphers=+aes128-cbc,3des-cbc \
  root@127.0.0.1 "command"
```

The device shell has no `wc`, `head`, `ps`, `md5`, `syslog` or `strings`. Use `ls -t`, `cat`, `grep`, `find`, `rm`,
`date`, and do the rest locally after `scp`.

## Debug harness

Implemented in `src/App/AppDelegate+DebugHarness.m`, routes in `src/App/TGDebugHarnessRoute.m`. Commands act on the topmost controller of the selected tab.

- `telegramdev://touch/X/Y` and `hold/X/Y/MS`: tap or hold, in points (screenshot pixels divided by 2). They reach only
  `UIControl`s, not table rows.
- `tap/N` or `tap/S/R`: select a table row. `tab/N`: switch tabs.
- `type/TEXT`: type into the first responder. `scroll/N`: a raw pixel offset, not a row index.
- `stickers`, `clearpositions`, `screenshot` (window only, no status bar).
- Wait 1 to 2 s between a tap or scroll and the next screenshot: transitions are animated.

Full-screen: `/tmp/screenshot /tmp/out.png` on the phone (built from `tools/device/screenshot.m`, pushed once), then
`scp` the PNG back. Zoom it with nearest-neighbour (see `look-verify`).

## Crash logs and debugging

- `/var/mobile/Library/Logs/CrashReporter/<Process>_<timestamp>_<device>.plist`: `cat` it; the text is in `description`.
- Symbolicate against the binary deployed at crash time: `atos -arch armv7 -o build/harness/Telegram.app/Telegram -l <loadBase> <addr>...`.
  A rebuild after the crash gives wrong names; confirm the log postdates the last deploy.
- There is no syslog on the device. Write debug lines to a file in `/tmp`, `cat` it over SSH, then remove the write.

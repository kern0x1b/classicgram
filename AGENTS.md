# Classicgram

Telegram client for 32-bit armv7 iPhones and iPads on iOS 6: Objective-C against the iOS 6 SDK, TDLib loaded with
`dlopen`. Building, installing and the layout are in `README.md`; task guides are in `.claude/skills/`.

## Build and check

- Every command below is a subcommand of `"$REVENANT_PATH/xmakew"`, never a system xmake; `REVENANT_PATH` names a
  revenant checkout.
- Configure once per worktree: `f -P . -p iphoneos -a armv7 -y`. The build needs the git-ignored
  `src/Resources/Config/tg_config.h`: `l -P . scripts/worktree-prepare.lua` copies it from the main checkout.
- A change is done when `build -P . -y` and `check -P .` pass.
- A moved screen: `l -P . tools/screens/register.lua <area> <name>`, then `build -P . -y Telegram-harness`.
  `l -P . tools/screens/check_screen.lua <scratch dir> screens/<area>/<name>.tsx` checks one spec alone.
- Integration gate, on a clean tree: `tools/screens/gate.zsh` (host tests, harness, demo, checks).
  `uigen.app.json`, `xmake-requires.lock` and goldens are committed at integration, not by a worker.
- Judge a UI change against the same region before it, zoomed with nearest-neighbour.

## Code

- The iOS 6 SDK is the ceiling: `UITableView` lists, computed `CGRect` layout, `UIAlertView`/`UIActionSheet`.
  Never a literal screen width.
- TDLib ids are `long long`. `file.id` is session-local: persist and cache by `remote.unique_id`.
- New code reads TDLib through the generated `TD` classes and sends `TD` requests, not dictionary keys; a `switch`
  over a `kind` has no `default`. `tdlib/td_api.tl` is replaced only by `tools/tdlib/update.lua`.
- Authority: look from Telegram for iOS of 2013, behaviour from the modern client, this repository's code last.

## Product decisions (changing one is a defect)

- Every message, service lines too, is in a bubble, except round video, stickers, animated emoji and dice.
- No square corners; a picture in a bubble takes the bubble's radius.
- The timestamp plate is beside the bubble, never on the artwork.
- A navigation-bar button raises a system `UIActionSheet` or pushes a screen.
- One theme; the app icon stays as it is.
- No advertising or sponsored messages: never call `getChatSponsoredMessages`; remove any that renders.

## Account, device, worktrees

- Never act on the signed-in account (send, call, forward, react, delete, join, block, report), and add no debug URL
  that does.
- Keep device addresses and credentials out of the repository.
- The device is not a build server. Replace the binary, not the bundle, with `tools/device/swap_app_files.lua`; stop
  the app with SIGTERM before SIGKILL, or TDLib can lose the session.
- Work in a worktree, not the main checkout; never discard work that is not yours.

## Rules

- classicgram is built on revenant. What it needs from revenant is an issue in revenant; a new revenant comes in by
  moving this repository's pin in `xmake-requires.lock`.
- The cause is fixed where it is: no stubs, hard-coded answers or special cases for one test, no silenced error or
  loosened check.
- An upstream's own build and scripts (TDLib's and opus's CMake projects) run as the upstream ships them and are never
  ported.
- Before writing an API or a tool, look for an open-source implementation (MIT, BSD, Apache-2.0, zlib or public
  domain, licence kept in `LICENSES/`); GPL, LGPL and leaked code is read, never copied.
- Every upstream (TDLib, revenant) is pinned to an exact version; a build never fetches a newer one by itself.
- No rebase, amend, reset, stash or force push. Commit messages are in English. The repository is public: nothing
  personal or secret is committed (phone numbers, device identifiers, Wi-Fi names, account data, keys).
- Stop only processes you started, by pid. Volumes, partitions, quotas and system settings (`diskutil`, `mdutil`,
  `tmutil` and the like) change only after the owner's explicit yes; nothing temporary is left at the system level.
- Scratch and builds of a task live in its worktree and go with it; never delete a cache a build will use again.
- Tracked files hold no path of this machine and no link to a file outside the repository; an upstream is named by
  its version or commit. Describing where a tool keeps its cache (`~/.revenant`, `~/.xmake`) is fine.
- Never print the Wi-Fi password or the login number; never touch the owner's personal data, photos, files or accounts.
- Remove a test app or probe and its data, and any screenshot, when its check is done; rnhost, Telegram13 and the
  owner's apps stay installed.

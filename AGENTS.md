# Classicgram

Telegram client for armv7 iPhones and iPads on iOS 6: Objective-C against the iOS 6 SDK, TDLib loaded with `dlopen`.
Building, installing and layout: `README.md`. Task guides: `.claude/skills/`.

## Build and check

- Run every command as `xmake <task> -P .` with Homebrew's xmake 3.1.3; `xmake.lua` takes the toolchain as an addon and
  the revenant packages from their repository, so no checkout path is set.
- Configure once per worktree: `f -P . -p iphoneos -a armv7 -y`, and `l -P . scripts/worktree-prepare.lua` to copy the
  git-ignored `src/Resources/Config/tg_config.h` in.
- Done means `build -P . -y` and `check -P .` pass.
- Moved screen: `l -P . tools/screens/register.lua <area> <name>`, then `build -P . -y Telegram-harness`.
- Integration gate on a clean tree: `tools/screens/gate.zsh`. `uigen.app.json`, `xmake-requires.lock` and goldens are
  committed at integration, not by a worker.

## Product decisions (changing one is a defect)

- Every message, service lines too, is in a bubble, except round video, stickers, animated emoji and dice.
- No square corners. A picture in a bubble takes the bubble's radius.
- The timestamp plate sits beside the bubble, never on the artwork.
- One theme; the app icon stays as it is.
- No advertising: never call `getChatSponsoredMessages`; remove any sponsored message that renders.

## Code

- The iOS 6 SDK is the ceiling. Never a literal screen width.
- TDLib ids are `long long`. Cache by `remote.unique_id`, never by session-local `file.id`.
- Read and send TDLib through the generated `TD` classes, not dictionary keys. A `switch` over a `kind` has no `default`.
  `tdlib/td_api.tl` is replaced only by `tools/tdlib/update.lua`.
- Apple's iOS 6 Human Interface Guidelines (2012-12 edition) come first. Then the look of Telegram for iOS of 2013, the
  behaviour of the modern client, and this repository's code last. A rule here that contradicts the guidelines is wrong.
  The guidelines decide which control, where it sits and what it does; every control is drawn in the app's own style.

## Swift packages

- `Packages/` hold the Swift rewrite: SwiftUI first, UIKit only where SwiftUI cannot, standard APIs only, minimum
  iOS 17 and macOS 14.
- Every package and every screen builds, tests and previews on both iOS and macOS. An iOS-only modifier sits under
  `#if os(iOS)` with the standard macOS counterpart beside it; shared views import no UIKit.

## Account and device

- Never act on the signed-in account (send, call, forward, react, delete, join, block, report). Add no debug URL that does.
- The device is not a build server. Replace app files only with `tools/device/swap_app_files.lua`. Stop the app with
  SIGTERM before SIGKILL, or TDLib can lose the session.
- Keep device addresses and credentials out of the repository.

## Rules

- Revenant and its toolchain are upstream. What classicgram needs from them is an issue there; a new one comes in by
  moving its pin: the toolchain addon's commit in `xmake.lua` and `xmake-addons.lock`, revenant's commit in
  `xmake-requires.lock`.
- Fix the cause where it is: no stubs, hard-coded answers, special cases for one test, silenced errors or loosened checks.
- Before every change, ask whether it is a crutch: a script doing by pattern what needs reading, a workaround, a
  hard-coded value, a special case, a copy of a standard tool, a manual step over a broken one. If it is, find another way.
- Source files carry no comments, except licence notices and lines a tool reads.
- Upstream build scripts run as shipped and are never ported. Every upstream is pinned to an exact version.
- Reuse open-source code only under MIT, BSD, Apache-2.0, zlib or public domain, licence in `LICENSES/`. GPL, LGPL and
  leaked code is read, never copied.
- Work in a worktree, never the main checkout. Never discard work that is not yours.
- No rebase, amend, reset, stash or force push. Commit messages are in English.
- The repository is public. Nothing personal or secret is committed; tracked files hold no path of this machine
  (`scripts/check-tracked-files.lua`).
- Test data, fixtures and previews use invented people only: no real name, login, phone number or e-mail, the owner's
  least of all. `scripts/check-tracked-files.lua` rejects the account name of the machine it runs on.
- Stop only processes you started, by pid. System settings (`diskutil`, `mdutil`, `tmutil`) change only after the
  owner's explicit yes.
- Never print a Wi-Fi password or a login number. Never touch the owner's data, photos, files or accounts.
- Remove a test app, probe, its data and any screenshot when its check is done. The owner's apps stay installed.

## Skills

- `build-and-verify`: the build, worktrees, lint checks.
- `device-deploy`: a device: deploy, SSH, debug harness, crash logs.
- `look-verify`: judging a screenshot.
- `objc-ios6`: layout, alerts, networking and TDLib requests in this codebase.

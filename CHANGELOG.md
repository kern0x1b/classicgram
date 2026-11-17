# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/); this project does not
publish versioned releases, so changes are grouped under **Unreleased** and dated
when they land on `main`.

## [Unreleased]

Classicgram is developed continuously on `main`; there is no tagged release.
The [feature table](README.md#feature-table) is the authoritative statement of
what works. Notable recent changes:

- TDLib's schema is vendored in `tdlib/` pinned to the commit the library is built from, and
  `tools/tdlib` generates typed Objective-C models, request classes and per-type `kind` enums from it at
  build time, with a runtime in `src/Wire/TD` and host tests in `tests/td_models`. The client reads
  and builds its TDLib data through these models; `AGENTS.md` directs all new code through them.
- The build is driven by xmake (`xmake.lua`, `xmakew`); see [Building](README.md#building).
- The project is presented consistently as **Classicgram**: the README title, the in-app
  Settings footer (which now also states it is an unofficial client using the Telegram API), and
  the repository name all match the app.
- Repository history was reset to a single commit; community health files (this changelog,
  CODEOWNERS, editorconfig, issue/PR templates, SECURITY, CONTRIBUTING, CODE_OF_CONDUCT) were
  added.

## [1.0.1] - 2026-09-14

Redraw the app icon in a period-correct iOS 6 skeuomorphic style: a saturated
vertical blue gradient, an embossed white speech-bubble "C" with a drop shadow,
edge vignetting, and a baked-in glossy top-half sheen (painted in, not left to
the system). No functional changes.

## [1.0] - 2026-09-13

First public release as **Classicgram**, an unofficial Telegram client, distributed as a
Cydia `.deb` (`com.kern0x1b.telegram`) for armv7 + arm64. The [feature table](README.md#feature-table) lists what the client
does; the app reports its Telegram feature-parity version (1.16.48) in Settings,
while `1.0` is the release/package version.

[Unreleased]: https://github.com/kern0x1b/classicgram/compare/v1.0...HEAD
[1.0]: https://github.com/kern0x1b/classicgram/releases/tag/v1.0

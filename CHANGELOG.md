# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Each version is the package
version set in `xmake.lua` and is dated when it is released. The
[feature table](README.md#feature-table) is the authoritative statement of what works.

## [Unreleased]

## [1.1.0] - 2026-12-07

### Changed for users

- Settings, profile, chat list, stickers, stars and premium screens are built from shared table and
  screen specs; layout is checked against golden images so screens keep their look.
- Failed reads and writes are shown instead of being replaced by empty or zero values: a failed resend,
  a failed chat, contact, story or profile read, a failed setting write, a missing Stars amount, and a
  Business Start Page that cannot load (its Save stays blocked).
- Stars: paid media unlocks pay only the confirmed price, and payment provider links must use https.
- Web Apps: buttons open a Web App session; pages load web addresses only, and the payment web view
  refuses other schemes.
- Chat list and chats: opening a chat with unread messages lands on the first unread message; failed
  name lookups are retried at most three times per session; an unresolved sender is shown as Unknown.
- Stickers: sticker covers are decoded off the main thread and cancelled when the screen closes; the
  Stickers screen redraws once per burst of updates; only the sticker lists on the visible page are built.
- Photos and wallpapers are encoded and resized off the main thread, so sending a photo or picking a
  chat wallpaper no longer stalls the interface.
- Launch: the localization index is loaded from a generated file, and chat history, chat avatars, chat
  cell icons and emoji titles are prepared in the background.
- Profile: live status date, photo prefetching, and a cached verification badge that is kept when the
  same badge is applied again.
- Preferences with a fixed set of values (message font size, account slot, suggest mode, notification
  tone, chat list layout, voice rate) reset or refuse a stored value outside that set.
- Translation and language: no English default for the language pack, the translation target or the
  TDLib system language; a missing locale is reported as an error. The language list stays hidden when
  its remote request fails.
- Smaller fixes: recent hashtag suggestions can be removed from search; topic chats open the day
  calendar and jump to dated messages; channel profiles show the similar channels count; forum groups
  have a View as Topics switch; Ask a Question opens the support account; the recovery code screen can
  cancel the recovery e-mail verification; the Stars balance follows account updates; VoiceOver skips
  absent message text.
- Passkey functions are a deliberate gap on iOS 6.
- Launch no longer waits on the main thread for the chat history cache, and picking a profile or story
  photo encodes it in the background; chat list swipe actions are built when a row is swiped.
- A profile photo that fails to encode no longer leaves the next pick marked as a public photo.
- A cached chat folder that no longer exists on the server is removed instead of failing with "Not Found"
  at every launch.

### Developers

- TDLib data is read through the generated typed models. Update routing, switches over TDLib kinds and
  request decoding name every case; there is no `default` over a kind, and a missing field is a decode
  fault rather than a guessed value.
- Screens reach TDLib through per-area service facades (chat, messages, settings, stars, premium,
  stories, groups, media and others); the older `TGClient` wrapper methods without callers were removed.
- Message presentation (text, sender, reply, reactions, polls, media and similar) is derived in one
  place from the typed message; the flat dictionary keys it replaced are gone.
- Build and tooling: source checks run through one lint package; the device swap tool replaces app
  files with verified backups and rollback; the screen gate runs the host tests, harness and checks.
- Demo mode has its own `TelegramDemo` target with fake data.
- Maintenance docs and skills were brought in line with the current tooling.

## [1.0.2]

No tag or separate release notes were kept for 1.0.2. The list below is taken from the commit history
between 1.0.1 and the start of the 1.1.0 changes.

- Calls run on tgcalls and WebRTC instead of the discontinued libtgvoip 2.4.4.
- Video stickers play in chat; sticker sets show the real sticker in their tiles and covers.
- Chats: a message starting with a slash offers quick replies; a group message says which identity it
  will be sent as; a forwarding picker puts the chats you forward to most at the top; a contact can be
  exported as a vCard; a sender's chosen name colour is shown; verified, scam and fake chats are marked
  in the list; a premium star shows in the chat header and list rows; an emoji effect set by the other
  side plays; a bot can be added to a group from its link.
- Stars: the payer of a Stars reaction is shown. Stories can go to everyone while hiding from some people.
- Business: opening hours are shown to visitors and stored.
- Fixes: a message can be sent into a Saved Messages topic; TDLib's databases are kept when the app
  launches in the background; the armv7 TDLib library loads on iOS 6; a channel photo shows for an
  anonymous admin.
- Packaging: the app is built with xmake and packaged as the Cydia `.deb` through Charon.
- Developers: TDLib models are generated from the vendored schema, and updates are routed by TDLib kind.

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

[Unreleased]: https://github.com/kern0x1b/classicgram/compare/v1.1.0...HEAD
[1.1.0]: https://github.com/kern0x1b/classicgram/releases/tag/v1.1.0
[1.0.2]: https://github.com/kern0x1b/classicgram/compare/2eb83eb1...5b050e02
[1.0.1]: https://github.com/kern0x1b/classicgram/compare/v1.0...2eb83eb1
[1.0]: https://github.com/kern0x1b/classicgram/releases/tag/v1.0

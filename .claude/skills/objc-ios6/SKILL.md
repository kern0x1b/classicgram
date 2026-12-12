---
name: objc-ios6
description: Use when writing or reviewing Objective-C for this codebase: choosing a layout approach, an alert or action-sheet API, a networking call, or anything touching a TDLib id or file id.
---

# Objective-C on the iOS 6 SDK

Target: iPhone 4S and iPad 2, iOS 6.1.3, armv7, built against the iOS 6 SDK only (`-miphoneos-version-min=6.0`), ARC on.
Later SDK headers are absent at compile time, whatever the runtime supports.

## Not available

- `UICollectionView`: `UITableView` is the only scrolling list.
- Auto Layout, `NSLayoutConstraint`, `UIStackView`: frames only.
- `UIAlertController`, `UNUserNotificationCenter`, `WKWebView`, `NSURLSession`, CallKit, PushKit, LocalAuthentication.

Check a suggestion from a modern reference against the SDK before writing code, not after it fails to compile.

## Use instead

- Layout: `CGRectMake` frames and `autoresizingMask`, computed in code. Never hard-code `320`: derive widths from the
  owning view's bounds (the iPad is 768 pt wide).
- Alerts and action sheets: `UIAlertView` and `UIActionSheet`; `TGActionSheetIndexBuilder`
  (`src/Utilities/TGActionSheetIndexBuilder.h`) builds an action sheet's buttons. Which one to use is Apple's iOS 6 HIG.
  No `TGPopupMenu`.
- Networking: `NSURLConnection`. `UIWebView` only where necessary.
- TDLib methods go into the matching `TGClient+<Feature>.m` category (`+Stickers`, `+Privacy`, `+ChatList`), not into
  the growing `TGClient.m`.

## TDLib ids

- Every id (`chat_id`, `message_id`, `user_id`, `file.id`) is `long long`. `NSInteger` or `int` truncates on armv7.
- `file.id` is session-local and never persisted. Key anything that survives a relaunch on `file.remote.unique_id`
  (`TGRemoteUniqueId(file)`, see `TGClient+Stickers.m`).
- TDLib is `dlopen`ed (`libtdjson.dylib`), with no static binding. Look in `TGClient.h` and its categories for a wrapper
  before writing a raw JSON request.

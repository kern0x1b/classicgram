---
name: objc-ios6
description: Use when writing or reviewing Objective-C for this codebase: choosing a layout approach, an alert or action-sheet API, a networking call, or where a TDLib request goes.
---

# Objective-C on the iOS 6 SDK

Target: iPhone 4S and iPad 2, iOS 6.1.3, armv7, built against the iOS 6 SDK only (`-miphoneos-version-min=6.0`), ARC on.
The `sdk-ceiling` check refuses later API. Check a suggestion from a modern reference against the SDK before writing it.

- Layout: `CGRectMake` frames and `autoresizingMask`, computed in code, widths from the owning view's bounds (the iPad
  is 768 pt wide).
- Alerts and action sheets: `TGAlertView` and `TGActionSheet` (the `raw-alerts` check refuses a raw `UIAlertView` or
  `UIActionSheet`); `TGActionSheetIndexBuilder` builds an action sheet's buttons. Which one fits is Apple's iOS 6 HIG.
  No `TGPopupMenu`.
- Networking: `NSURLConnection`. `UIWebView` only where necessary.
- A TDLib request goes into the matching `TGClient+<Feature>.m` category (`+Stickers`, `+Privacy`, `+ChatList`), not
  into `TGClient.m`.

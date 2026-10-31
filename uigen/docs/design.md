# uigen: a generic UI generator for iOS 6 apps

Status: approved at the go; built in phases P1 to P3 (section 12), the 10-screen proof (P4) follows them. Measurements come from the worktree `screenspec2` at main `6e6eee2b`, read in the session that wrote this revision; each measured value names its file and lines. "Estimate" marks a projection, not a measurement. Code lines are `.h` plus `.m` unless stated otherwise; spec lines are file lines.

## 0. Summary

- uigen generates native iOS 6 UIKit code at build time from data. Nothing runs as script and no JavaScript engine ships in the app.
- The data uses React Native and React names where they exist: spec files are a static subset of TSX (JSX with literal props, no code); styles are `StyleSheet.create` objects in `.ts` files, with a small set of named extensions (states, scale variants, slot styles, path values).
- One parser (about 450 Lua lines, estimate) reads both kinds of file, and it refuses anything outside the subset with a line and column. TypeScript and editors see the same types, from a generated `.d.ts`.
- Layout: a flexbox subset computed to CGRects by our own engine (estimate 700-900 lines, host-tested), not Yoga. Yoga's library is 11,789 source lines (19 `.cpp`, 59 headers, tests excluded) and about 96 KB of armv7 `__text`.
- Appearance lives only in style files. Hand-written Objective-C carries no look; the per-chat bubble colour is a runtime override of a token, not code.
- Custom components (chat bubble, media viewer, CGContext icons) are plugins: an ObjC class registered by name with a catalog entry that lists properties, events and style slots.
- Hand code per screen is one bridge: it calls the app's library, maps library models to UI DTOs and performs business actions. It holds no UIKit, no navigation and no knowledge of the caller.
- Accounting is unchanged: marginal per screen = bridge lines after − controller and data-source lines before + spec lines after − before. One-time cost is new lines in `uigen/` and app glue. The stop rule reads the marginal average only.

## 1. Boundary

uigen knows nothing about the app: no TDLib, no TGClient, no `TG`/`TD` names, no Telegram look. The app supplies a configuration, screen files, style files, plugins and bridges. A bridge is hand-written code that calls the app's own library, maps library models to UI DTOs and performs business actions. It contains no UIKit and no navigation, and it does not know which screen called it.

## 2. Layout

```
uigen/                          generic; extractable as is
  generator/*.lua               reader, checker, emitters, prefix rewrite (xmake runs them)
  schema/catalog.json           component kinds: props, value types, events, style slots, children
  dts/                          emitter for the generated .d.ts and jsx-runtime
  runtime/UG*.{h,m}             iOS 6 kit: table, cells, text, image, buttons, switch, flex engine, path drawing
  tests/lua/, tests/host/       generator selftests with golden output; ObjC host tests of pure logic
  lint/*.lua                    no-app-identifiers, no-comments, sdk-ceiling
<app>/ui/                       app-specific
  app.json                      prefix, targets, accessor templates, plugin registrations
  styles/*.ts                   tokens and StyleSheet.create objects
  screens/<area>/<name>.tsx     one screen: contract + view tree
  plugins/<Name>.{h,m}          hand-written plugin components (custom drawing)
  bridges/<Name>Bridge.{h,m}    hand-written bridges, one per screen
```

Prefix. The runtime uses the neutral prefix `UG`, so `uigen/` holds no app identifier. At build the generator copies `runtime/` to `build/generated/uigen/` and rewrites `UG` followed by an uppercase letter to the app prefix. Rejected: a macro alias per symbol (doubles the symbol table, makes crash logs unreadable). Enforcement: lint `no-app-identifiers` fails on `TG`, `TD`, `Telegram` or `tdjson` as whole words under `uigen/`.

## 3. Spec formats

### 3.1 Decision

- Screens: `.tsx`, a static subset of JSX. One file per screen, holding the contract object and one element tree.
- Styles: `.ts`, `export const tokens = {...}` and `export const styles = StyleSheet.create({...})`, the RN style objects with the extensions in section 5.
- App configuration and the catalog: JSON. JSON is a subset of the same literal grammar, so the same reader reads it.
- Not chosen: YAML (xmake ships no YAML module; `import("core.base.yaml")` fails with "not found", so we would write and maintain a parser), TOML-like (no standard tree form for nested screens), plain JSON trees (no editor support, every key quoted).
- xmake's own `core.base.json` is not used for screens: it accepts duplicate keys silently and returns `nil` on a trailing comma with no position (probed).

### 3.2 The subset (anything else is a declared parse error)

- Module: `import type {...} from "..."`, `import {...} from "..."` with names only, one `export const contract: ScreenContract = <literal>;`, one `export default <element>;`. Nothing else at top level.
- Bindings: `dto` (the screen's content), `item` (only inside a list template), `delegate` (bridge methods), `actions` (generator-owned actions declared by the contract), `styles` and `tokens` (style files). The generated `.d.ts` declares them, so the author writes no `declare` lines.
- Elements: `<Name attr=... attr={...}>children</Name>` and self-closing; names must be a catalog kind. Boolean shorthand (`destructive`) means `true`, as in JSX. Fragments and namespaces are refused.
- Attribute values: a string literal, a number, `true`, `false`, `null`, a literal object or array, or `{path}` where path is an identifier and dots rooted at a binding. Inside a literal object or array, a value may be a binding path (`{hasPoint: dto.hasPoint}`); nothing else non-literal may appear there.
- Literals: string (double or single quotes), number, boolean, null, arrays, objects with identifier or string keys. No template strings, spreads, computed keys, calls, `new`, arithmetic, comparison, `&&`, `||`, `? :`, arrows, functions, hooks, `this`, `await` or assignments.
- Children: elements, or `{path}` text in a `<Text>` element. Lists are not `map`: a list is `<FlatList data={dto.x} keyExtractor="id">` with exactly one element child as the template.
- Events: a value is one of `{delegate.name}` (a bridge method, called with the payload the catalog declares), `{actions.name}` (a contract action), or a declarative object with a fixed key set: `{select: true}`, `{choose: "name"}` (a contract choice), `{navigate: {to: "Screen", params: {...}, onResult: delegate.name}}`, `{alert: {...}}`. A bare string is never an event.
- Contract strings declare bridge methods and contract entries; the tree refers to them only through `delegate.`, `actions.`, or the names listed above, and the generator checks every reference against the contract.
- Conditionals: `when={dto.flag}` on any element (not RN; declared extension). No `&&`.
- Extension components: `Screen`, `Section`, `Cell`, `Checkmark`, `Map` are catalog entries that are not RN names. The closest RN names are `ScrollView` and `SectionList`; the table kit needs the extensions to keep the existing row kinds (section 7).

Every construct outside this list fails with file, line and column, and the message names the construct ("arrow function is not in the spec subset; use a list template or a delegate method").

### 3.3 Evaluation: parser size and error quality

| Option | Parser (lines, estimate) | Checker (lines, estimate) | Errors | Editors and TypeScript |
|---|---:|---:|---|---|
| TSX subset (chosen) | ~450 (tokenizer, recursive descent, literal values) | ~350 (catalog, bindings, delegate members, style refs) | position on every error; construct named | syntax highlighting, prettier, `tsc` with the generated `.d.ts` |
| Strict JSON reader | ~200 | ~350 | position; must add a duplicate-key check | JSON schema only |
| YAML subset | ~400 (indentation, flow forms) | ~350 | indentation errors are easy to make and hard to read | YAML schema only |
| TOML-like | ~300 | ~350 | poor for nested trees | weak |

The TSX subset costs about 550 more lines than the JSON reader, once (estimate). It buys editor support. Line counts of the examples in appendix A are reported in appendix A itself, not claimed here.

### 3.4 Two checkers, one source

The generator's checker (Lua, required, no Node) and TypeScript (optional, editors and CI when Node exists) read the same `catalog.json` and the same contract. The generator emits the `.d.ts` from the same data, so the two cannot drift. `jsx-runtime` maps catalog kinds to `IntrinsicElements`, so `tsconfig` needs `"jsx": "react-jsx"` and `"jsxImportSource": "uigen"`. Limit: a file that TypeScript accepts but the subset refuses is caught by the generator, not by the editor, until an ESLint rule for the subset is added.

## 4. The screen contract

The contract is an object literal in the same file as the view tree. It declares what the bridge provides and what the generator owns.

- `content`: the UI DTO, typed: `text`, `bool`, `int`, `int64`, `double`, `list` of an `item`, `object`.
- `item`: the record type of list rows. `item.selected` is generator state when the screen selects.
- `input`: typed screen inputs, passed as the first argument of each bridge call.
- `load`: one bridge method returning `content` or an error. The generator owns `loading`, `loaded`, `failed`, and the declared failed footer or toast.
- `save`: one bridge method taking named fields and returning an error. The generator owns in-flight, the guard, success (pop or toast) and failure (alert or toast). `canSave` is generator-owned: `TGFormCanSave(loaded, failed, readOnly)` (`src/Utilities/TGFormSaveState.h`), so Save stays disabled until the read has succeeded.
- `select`: single or multi, typed id, the initial set from `content`.
- `derived`: bridge getters called with named generator state, returning text, bool or int.
- `observe`: notification names from the app's catalog; each one triggers `load`.
- `navigate`: targets are screen names with typed `params`; a result is delivered to a named bridge method. Unmigrated controllers are declared as legacy targets with their class and init selector.

Naming follows React Navigation (`navigate(to, params)`) and React (`onPress`, `onValueChange`, `value`, `keyExtractor`, `data`).

## 5. Styles

### 5.1 The language

A style file is TypeScript with two exports. `tokens` holds theme values. `styles` is `StyleSheet.create({...})`, whose entries are RN style objects.

- Property names are RN names: `backgroundColor`, `borderRadius`, `borderWidth`, `borderColor`, `opacity`, `shadowColor`, `shadowOffset`, `shadowRadius`, `shadowOpacity`, `fontSize`, `fontWeight`, `fontFamily` (`System` only), `color`, `textAlign`, `textShadowColor`, `textShadowOffset`, `textShadowRadius`, `flex`, `flexDirection`, `justifyContent`, `alignItems`, `alignSelf`, `padding*`, `margin*`, `width`, `height`, `minWidth`, `maxWidth`, `minHeight`, `maxHeight`, `position`, `top`, `left`, `right`, `bottom`.
- Colours: `#rrggbb`, `#rrggbbaa`, `rgba(r, g, b, a)` with integers 0–255 and `a` in 0–1, and `rgb(r, g, b)` with floats 0–1 where the code uses floats (the grouped footer's green is `colorWithRed:0.16f green:0.55f blue:0.16f`, so the float form keeps it exact).
- Tokens: `tokens.accent` anywhere a value is allowed. Tokens may refer to other tokens; cycles are an error.
- States (extension): nested keys `pressed`, `disabled`, `selected`, `highlighted`, with the same property names. A state inherits the base entry and overrides what it names.
- Cascade: RN array order (`style={[styles.base, styles.plate]}`, later wins). Inheritance, as in CSS, for `color`, `fontSize`, `fontWeight`, `fontFamily`, `textAlign`, `textShadow*`: a `Text` takes them from its nearest parent that sets them.
- Scale variants (extension): a key `"@2x"` inside an entry applies when the screen scale is above 1.5 (the same test as `TGIcons.m` line 90). Both variants are generated, so the runtime does one comparison.
- Slots (extension): a plugin declares slot names in the catalog (for example `tail`); a prop takes a style entry for the slot (`tailStyle={styles.tailOutgoing}`). Slot styles are ordinary entries.
- Path values (extension): a `path` prop takes an absolute-coordinate path string (`M`, `L`, `C`, `Z`, `H`, `V`), drawn with CGPath.
- Stretch (extension): `capLeft` (the legacy `stretchableImageWithLeftCapWidth:topCapHeight:` form the app uses today) and `capInsets` (`resizableImageWithCapInsets:`, available on iOS 6). Percentages are resolved at build from the PNG size.

### 5.2 Mapping to UIKit on iOS 6

| Property | iOS 6 mechanism | Limit |
|---|---|---|
| `backgroundColor`, `opacity` | `UIView` background and alpha | none |
| `borderRadius`, `borderWidth`, `borderColor` | `CALayer` corner radius and border | corners are all equal; per-corner radius needs a path mask (kit) |
| `shadow*` | `CALayer` shadow; kit sets `shadowPath` | offscreen cost, use sparingly |
| `backgroundImage` with `capLeft` or `capInsets` | `UIImage` stretchable images | PNG only; no SVG on iOS 6 |
| `linearGradient` (extension) | `CAGradientLayer` | two or more stops |
| `fontSize`, `fontWeight`, `fontFamily` | `UIFont` system fonts | custom fonts only through the app's bundle |
| `textShadow*` | `UILabel` or `UIButton` `titleLabel` shadow | one shadow per label |
| `flex*`, `padding*`, `margin*`, `width`, `height`, `position` | our flex subset (section 6) | subset only |
| `path` | `CGPath` in a `drawRect:` or a cached `UIImage` | colours come from tokens |

Hairlines: the kit computes the device hairline from the screen scale; the sample's hairlines are colours, not widths, so the width rule is not needed for the examples.

### 5.3 Tokens and runtime overrides

Tokens are resolved when the generator runs. The only runtime change of appearance is an explicit override: a token marked `overridable` may be replaced at runtime by the bridge. The sample has one such case: `TGBubbleCellBase.m` line 195 uses `TGActiveChatThemeBubbleMineColour(item.chatId) ?: [theme bubbleMineColour]`, so a per-chat colour overrides the outgoing bubble token. Any other runtime colour is a bug in the app, not a style.

### 5.4 From styles to code

The generator reads `styles/*.ts` with the same parser, resolves tokens, states, cascade and scale variants for every (component kind, style reference, state, scale) the specs use, and emits `UGStyles.h` and `UGStyles.m`: `static const` records per resolved entry, colours as `uint32_t` RGBA, fonts as enum plus size, images as resource names with caps, paths as generated `CGPath` calls. The runtime never parses text. Resolution errors (unknown token, unknown style, unknown property, a value of the wrong type, a missing image asset) are build errors with file and line.

### 5.5 Examples from this app

Each example gives the values the cited code uses, read in this session. Localization keys and labels are placeholders. Each example lists its source lines.

Example 1, nav-bar plate button. Source: `src/Theme/TGIcons.m` lines 87 (height 30), 90 (scale test), 93–113 (images and caps), 125–139 (label, font, shadow).

```ts
export const tokens = {
  plateText: "#FFFFFF",
  plateShadowDone: "rgba(4, 38, 81, 0.3)",
  plateShadowPlain: "rgba(14, 40, 77, 0.4)",
};
export const styles = StyleSheet.create({
  plate: {
    height: 30, paddingHorizontal: 7,
    backgroundImage: "HeaderButton", capLeft: 6,
    pressed: {backgroundImage: "HeaderButton_Pressed"},
  },
  plateDone: {
    backgroundImage: "HeaderButton_Blue", capLeft: "50%",
    pressed: {backgroundImage: "HeaderButton_Blue_Pressed"},
  },
  plateTitle: {
    color: tokens.plateText, fontSize: 12, fontWeight: "bold",
    textShadowColor: tokens.plateShadowPlain, textShadowOffset: {width: 0, height: -1},
    "@2x": {top: -1},
  },
  plateTitleDone: {textShadowColor: tokens.plateShadowDone},
});
```

The plate's width is the title width plus 14 (`TGIcons.m` line 127), which the layout engine expresses as `paddingHorizontal: 7`. The label lift of −1 on scale above 1.5 (line 90) is the `"@2x"` entry. The "done" look (`bold` in the code) selects the blue plate and the darker shadow; the title font is always bold 12 (line 125).

Example 2, chat bubble and tail. Source: `src/Theme/TGTheme.m` lines 278–279 (fills), 328–331 (border colour), 519–521 (radius); `src/Theme/TGIcons+MenuGlyphs.m` lines 584–604 (tail path, 6×10).

```ts
export const tokens = {
  bubbleOut: "#D3FBB1",
  bubbleIn: "#FBFBFB",
  bubbleBorder: "rgba(1, 41, 104, 0.204)",
  bubbleOutOverride: {token: "bubbleOut", overridable: true},
};
export const styles = StyleSheet.create({
  bubble: {borderRadius: 10, borderColor: tokens.bubbleBorder, backgroundColor: tokens.bubbleIn},
  bubbleOutgoing: {backgroundColor: tokens.bubbleOutOverride},
  tailOutgoing: {width: 6, height: 10, backgroundColor: tokens.bubbleOutOverride},
});
```

The spec uses the plugin: `<Bubble outgoing style={styles.bubble} tailStyle={styles.tailOutgoing} tailPath="M0 0 L0 10 C3 9 5 7 6 4 L0 4 Z" />`. The incoming tail is the mirror, `M6 0 L6 10 C3 9 1 7 0 4 L6 4 Z`. The border width is not read in this session and is left out. The bubble plugin receives the colours as resolved style values and draws only the geometry.

Example 3, grouped table cell and grouped footer. Source: `src/Theme/TGGroupedMetrics.m` lines 3–5 (46 / 8 / 14) and 13–15 (comment height = text + 14); `src/Theme/TGTheme.m` lines 276–291 (palette), 334–336 (list background), 384–400 (separator, grouped separator, footer font 14), 427 (footer colours).

```ts
export const tokens = {
  listBackground: "#FFFFFF",
  groupedSeparator: "#DFE3E8",
  textPrimary: "#111111",
  textSecondary: "#888888",
  accent: "#0779D0",
  footerCaption: "#697487",
  footerPositive: rgb(0.16, 0.55, 0.16),
};
export const styles = StyleSheet.create({
  sectionTitled: {height: 46},
  sectionUntitled: {height: 8},
  comment: {fontSize: 14, color: tokens.footerCaption, commentPadding: 14},
  commentPositive: {color: tokens.footerPositive},
  row: {backgroundColor: tokens.listBackground, borderBottomColor: tokens.groupedSeparator},
  rowTitle: {color: tokens.textPrimary},
  rowDetail: {color: tokens.textSecondary},
});
```

`commentPadding` is an extension: the total vertical padding added to the measured text height, as `TGGroupedCommentHeight` does. The row font sizes are not read in this session; they are read in P3 with the row kinds. The hairline in the plain table is `#E5E5E5` (`TG_HAIRLINE`, `separatorColour`), a different token from the grouped one.

Example 4, scope switcher. Source: `src/Views/UIButton+TGScopeButtonStyle.m` lines 7–33.

```ts
export const tokens = {
  scopeTitle: "#5C708B",
  scopeTitleOn: "#FFFFFF",
  scopeShadowOn: "rgba(17, 46, 92, 0.2)",
  scopeShadowOff: "rgba(255, 255, 255, 0.25)",
};
export const styles = StyleSheet.create({
  scope: {
    backgroundImage: "SearchBarScopeButton", capLeft: "50%",
    color: tokens.scopeTitle,
    textShadowColor: tokens.scopeShadowOff, textShadowOffset: {width: 0, height: -1},
    selected: {
      backgroundImage: "SearchBarScopeButton_Highlighted", color: tokens.scopeTitleOn,
      textShadowColor: tokens.scopeShadowOn,
    },
  },
});
```

Lines 16–17 fall back to an accent colour when the image is missing. That fallback is removed: a missing asset is a build error (section 5.4), so the switcher draws nothing it has not been given.

Example 5, action button. Source: `src/Theme/TGIcons.m` lines 272–297 (kinds, font 17, shadow offsets at line 280, shadow colours at lines 289–296).

```ts
export const tokens = {
  actionDestructiveShadow: "rgba(161, 6, 3, 0.5)",
  actionPositiveShadow: "rgba(18, 70, 6, 0.3)",
  actionPlainText: "#4A6587",
  actionPlainShadow: "rgba(255, 255, 255, 0.45)",
};
export const styles = StyleSheet.create({
  action: {
    fontSize: 17, fontWeight: "bold", color: "#FFFFFF",
    textShadowOffset: {width: 0, height: -1},
  },
  actionDestructive: {textShadowColor: tokens.actionDestructiveShadow},
  actionPositive: {textShadowColor: tokens.actionPositiveShadow},
  actionPlain: {
    color: tokens.actionPlainText, textShadowColor: tokens.actionPlainShadow,
    textShadowOffset: {width: 0, height: 1},
  },
  actionPlainHighlighted: {color: "#FFFFFF"},
});
```

The shadow offset is −1 for destructive and positive and +1 for plain (line 280). Destructive and positive titles are white in both states; the plain title is `#4A6587` and turns white when highlighted (lines 287–295).

Fallbacks found while reading: `UIButton+TGScopeButtonStyle.m` lines 16–17 (accent background when the image is missing) and `TGBubbleCellBase.m` line 23 (`kBubbleCellPlateFallbackCornerRadius = 10.5`). Both are values the design does not allow unless declared; each is reported as a behaviour change when the sample is migrated.

### 5.6 What the style language cannot express

- Per-corner radius, blur, gradients on arbitrary shapes, text outline, `letterSpacing`, `textTransform`: iOS 6 has no direct mechanism, so they are plugin drawing or unsupported (error, never silent).
- Geometry that depends on measured text or on the screen (a bubble that grows with its text, the tail placed beside a measured line): layout code, which lives in a plugin.
- Anything depending on the device at run time beyond scale (orientation-specific values, dynamic type, dark mode): not in v1.

## 6. Layout: our flex subset, not Yoga

Recommendation: our own subset engine, `UGFlex` in `runtime/`, computing CGRects from the RN flex properties. Estimate 700–900 lines of ObjC and 300 lines of host tests.

Subset: `flexDirection` (row, column; reverse values refused), `justifyContent` (flex-start, center, flex-end, space-between, space-around), `alignItems` and `alignSelf` (flex-start, center, flex-end, stretch), `flex` (grow only; `flexShrink` 0), `flexBasis` (number, percent), margins and paddings, `width` and `height` (number, percent, auto), min and max sizes, `position` absolute or relative with top, left, right, bottom, `display: none`. Refused: `flexWrap`, `gap`, `aspectRatio`, baseline alignment, `direction` (RTL), `elevation`, `overflow` other than hidden.

Yoga, measured this session:

- Library: `paseo-app/build/ref/paseo/node_modules/react-native/ReactCommon/yoga`. 19 non-test `.cpp` files, 59 non-test headers, 11,789 lines of `.cpp` and `.h` together (`cpp` alone is 6,183 lines).
- Standard library: the library includes only C and C++ standard headers, plus one `<android/log.h>` include (Android only; it needs a platform guard, to be confirmed in the P3 spike). No `std::optional`, `std::variant`, `if constexpr`, `std::string_view` or `std::span` appear in its sources (grep: 0 files), so C++17 would be enough for the library itself.
- Objects: 19 armv7 objects in `paseo-app/build/.objs/rn-yoga/iphoneos/armv7`, 181,220 bytes in total; `size -m` sums the `(__TEXT, __text)` sections to 96,358 bytes. An earlier figure of 100,967 bytes came from a different command and is not reproduced here; both are about 100 KB. The `__data` total was not re-measured.
- Build flags: RN compiles the set with `-std=c++20` (`paseo-app/docs/RN-MODULES.md` line 138).
- This repo: C++ with libc++ is already in use for iOS builds. `xmake.lua` line 190 (webm) and line 225 (yuv) compile with `-std=c++17` and `libcxx`; line 445 compiles tgcalls and tg_owt with `-std=c++20`. The toolchain is therefore not new. Whether Yoga links cleanly for armv7 iOS 6 is not verified here.

Why not Yoga now: 11.8k lines of vendored code, a pinned RN version to keep in step, about 100 KB of code on a 4S, and a C++ dependency in the kit, against a need the subset meets. Keep Yoga as the fallback if the subset proves too small; the spec subset would then not change.

## 7. Components: the RN vocabulary and what it degrades to

Standard RN names where UIKit has an equivalent. Extensions are named in the catalog and documented. Anything with no iOS 6 equivalent is declared unsupported: the generator refuses a spec that uses it, with the reason. Nothing is ignored.

| RN component or prop | iOS 6 implementation | Status |
|---|---|---|
| `View` | `UIView` | supported |
| `Text` (nested runs) | `UILabel`, attributed runs | supported; `numberOfLines` yes |
| `Image` | `UIImageView` from a bundled asset | supported; remote URLs only through the bridge |
| `ImageBackground` | `UIImageView` with caps | supported (extension `capLeft` and `capInsets`) |
| `ScrollView` | `UIScrollView` | supported |
| `FlatList`, `SectionList` | `UITableView` with cell reuse | supported; `numColumns` > 1 unsupported (UICollectionView is out of bounds for AGENTS.md) |
| `Pressable`, `TouchableOpacity` | `UIControl` subclass, pressed state | supported; `onLongPress` through a gesture recogniser |
| `TextInput` | `UITextField`; `UITextView` when multiline | supported |
| `Switch` | `UISwitch` | supported |
| `ActivityIndicator` | `UIActivityIndicatorView` | supported |
| `RefreshControl` | `UIRefreshControl` (iOS 6) | supported |
| `Modal` | `presentModalViewController` | full screen only; overlays unsupported (no `UIModalPresentationCurrentContext` before iOS 8) |
| `Alert.alert` | `UIAlertView` | supported up to two buttons and a text field |
| `ActionSheetIOS` | `UIActionSheet` | supported |
| `StatusBar` | application status bar style | supported |
| `Linking`, `Clipboard` | bridge action, `UIPasteboard` | supported |
| `KeyboardAvoidingView` | none | unsupported; a plugin may inset |
| `Animated` | `UIView` animations | unsupported in v1 except opacity and transform |
| `BlurView` | `UIVisualEffectView` is iOS 8 | unsupported |
| `Haptics` | `UIFeedbackGenerator` is iOS 10 | unsupported |
| `SVG` | none | unsupported; the `path` prop covers the shapes used here |
| `Dimensions` in specs | runtime values | refused: widths come from the layout (AGENTS.md) |
| `hitSlop` | kit hit test | supported |
| `elevation`, `gap`, `aspectRatio`, `flexWrap` | none in subset | refused |

Extensions in the catalog that are not RN names: `Screen`, `Section`, `Cell`, `Checkmark`, `Map`, `Bubble` (through a plugin).

## 8. Plugins

A plugin is a hand-written ObjC class for a component the kit cannot draw. It sits in the app, outside `uigen/`, and is registered by name.

- Catalog entry (in `app.json`): `{"kind": "Bubble", "class": "TGBubbleView", "props": {"outgoing": "bool", "tailPath": "path", "tailStyle": "style", "text": "text"}, "events": ["onLongPress"], "slots": ["tail"], "children": "none"}`.
- Interface: the class conforms to `UGComponent`, with four required selectors: `+ (instancetype)newWithProps:(UGProps *)props;`, `- (void)applyStyles:(UGStyleSet *)styles;`, `- (CGSize)sizeThatFits:(CGSize)size;`, `- (void)setEvent:(NSString *)name handler:(void (^)(id payload))handler;`. Drawing is `drawRect:` or a cached image from `UGPath`.
- The generator writes the registry (kind to class), checks at build time that each required selector is implemented (the same check as bridges, section 9), and gives the plugin's props and events the same type checking as kit components.
- A plugin receives its look as resolved style values and draws geometry only. The bubble plugin reads the tail path and colours from the style; the colours come from tokens, not from constants in the plugin.

## 9. Generated code and the bridge contract

For each screen the generator writes:

- `<P><Name>Content`: the DTO, typed.
- `<P><Name>Bridge`: the protocol. Its members are the contract's bridge methods plus every `delegate.` reference in the tree. Selectors and parameter types come from the contract. Every member is required.
- `<P><Name>Controller`: the UIKit controller on the kit's table controller. It owns the states, the selection, navigation and alerts, and calls only the protocol.
- The view tree, emitted as the table build function and the flex layout.

A missing bridge method is a check-time error: the generator reads each bridge's `@implementation` and fails on a missing selector. `-Werror=protocol` makes the compiler agree.

## 10. Library model to DTO: hand-written

Not generated. A generated mapper moves the same copy lines from the bridge into the spec, one line per field either way. Under the accounting this saves nothing, and it costs generator code. The sample has not yet been counted for field copies; P4 counts them before any claim is made.

## 11. What exists today, and where it goes

| Part (measured) | Lines | Destination |
|---|---:|---|
| Kit core: `TGTableScreen*`, `TGTableSection`, `TGTableRow`, `TGTableBarItem`, `TGTableOption`, `TGTableSlot`, `TGTableFormat`, `TGTableReloadCoalescer`, `TGSegmented*` (the controller `.m` is 1,462 lines and imports 22 app headers) | 3,145 | `uigen/runtime`, after app imports become providers (theme, strings, alerts, images) |
| Cells with generic drawing: badge, category header, chart, ranked bar, disk usage, colour swatch, location map, fingerprint, time picker, hosted view, rich footer, unread badge | 1,213 | `uigen/runtime` once colours come from tokens; most import `TGTheme` today (count confirmed in P1) |
| Cells with Telegram content: chat row, message row, event row, three sticker kinds, story preview, call summary, profile header, avatar loader | 1,597 | app plugins |
| Generator: `tools/screens` (5,656 lines, of which selftest 2,279) | 5,656 | `uigen/generator` and `uigen/tests`, rewritten for the subset, the catalog and styles |
| Theme: `src/Theme` | 2,659 | app. Tokens go to `styles/*.ts`; `TGTheme` stays app code behind a provider |
| Library components (8 files), fidelity presets (`tokens/fidelity.lua`, 10 presets) | 70 | presets become app style settings; components move or are dropped |
| UI lints (16 files under `tools/lint`) | 942 | generic rules to `uigen/lint`; Telegram-only rules stay |
| Strings generator and localization | 1,922 | app; uigen sees a string reference only |
| Screens: 138 controllers (`.m` 39,038 lines), 72 data-source files (6,750), all of `src/Screens` (120,940) | — | one bridge per screen; controllers and data sources are deleted screen by screen |

## 12. Phases, estimates and stop rules

Estimates are new lines only. Moved lines are reported but are not cost.

| Phase | Content | One-time new lines (estimate) | Stop rule |
|---|---|---:|---|
| P1 kit core | Move the 3,145 core lines; providers replace app imports; prefix rewrite; host tests | 350 | Stop if the core still imports an app header, or a host test fails |
| P2 parser and checker | TSX-subset reader, literal values, catalog and contract checks, `.d.ts` emitter, selftests | 1,350 | Stop if the subset cannot read the 138 existing screens once converted |
| P3 styles and layout | Style resolver and emitter, PNG caps, `UGFlex`, plugin registry | 1,100 | Stop if the subset engine fails the host golden tests against the cases in this design |
| P4 sample of 10 | Contract, view tree, bridge, deletion, per screen | measured per screen | After the first 5 screens: stop if the average marginal is 0 or more |
| P5 remaining screens | Batches of 10 | none | Stop if the marginal average over all migrated screens is 0 or more |
| P6 extraction | `uigen/` moves to its own repository; the app vendors it through a manifest with an identity check | 100 | Stop if the app build needs a file that is not in the manifest |

Estimated one-time cost: about 3,000 new lines plus app glue. Moved lines (about 6,000 kit and generator lines) are reported separately.

Accounting, fixed for every phase:

- Marginal per screen = bridge lines after (`.h` plus `.m`) − controller and data-source lines before (`.h` plus `.m`) + spec lines after − before (the `.tsx` file, counted as lines).
- One-time = new lines in `uigen/` and app glue (plugins excluded: they are per component, not per screen).
- Projection = average marginal × number of screens − one-time.
- The stop rule reads the marginal average only.

## 13. Sample evidence and violations

The 10 sample screens (Business Location, Similar Bots, Business Start Page, Close Friends, Saved Messages Tags, Secret Chat, Chat Folder Link Preview, Colour, Story Settings, Blocked Users as the list) have 2,235 hand-written lines before, measured this session with `wc`: 2,129 `.m` lines (12 files, controllers and the Similar Bots and Blocked data sources) plus 106 `.h` lines (11 headers; Blocked Users has no controller header). `TGBlockedListPaging.{h,m}` is shared support and is not counted.

Features the sample uses: load to typed content with a failed state (all 10); save with guard, typed error and pop or toast (Business Location, Business Start Page, Close Friends, Chat Folder Link Preview, Secret Chat TTL); single or multi selection (Close Friends, Chat Folder Link Preview, Colour); navigation with params and a result (Business Location, Business Start Page, Similar Bots, Story Settings, Blocked Users; Saved Messages Tags and Chat Folder Link Preview take params; Secret Chat opens an unmigrated chat controller); action sheets with choice ids (Saved Messages Tags, Secret Chat, Story Settings); a text prompt with a limit (Saved Messages Tags, twelve characters); notification observers (Saved Messages Tags, Secret Chat, Colour, Blocked Users); pagination and swipe removal (Blocked Users); plugin components (Saved Messages Tags glyph and badge, Secret Chat fingerprint, Colour swatch, Business Location map, the chat bubble in other screens).

Silent errors and defaults in the sample. Each becomes a declared state or error, and the migration reports each as a behaviour change:

- Story Settings: a failed count load shows 0.
- Secret Chat: a failed encryption-key read drops the fingerprint without a message.
- Chat Folder Link Preview: a failed title read falls back to cached titles and "unnamed chat".
- Blocked Users: a failed load-more adds nothing and shows nothing.
- Colour: an unknown colour is treated as none, and the selection is allowed.
- Story Settings reads and writes `NSUserDefaults` directly, which the preference rule forbids. It moves behind the bridge.
- Switcher and bubble fallbacks in section 5.5 (accent background; radius 10.5).

## 14. What remains untestable by data

- Pixels. Whether a bubble, a plate or a switch looks like the original needs screenshots, the look-verify skill, and a human. Data can prove the values are the ones declared, not that they look right.
- Text measurement and line breaking. Widths of labels depend on UIKit font metrics; host tests cannot measure them, so only device or simulator tests can.
- Timing and feel: animation curves, gesture thresholds, touch slop, scroll deceleration.
- Plugin geometry and drawing. A plugin's `drawRect:` is tested by its own tests, not by the generator.
- Runtime tokens. Overrides (per-chat colours) are checked for the names and the types, not for the colours chosen.
- Bridge behaviour. The generator proves the bridge has every method; whether the bridge calls the library correctly is a bridge test.
- Accessibility labels and VoiceOver. Not in the subset yet.

## 15. Decisions

Made at the go:

1. Screens are the TSX subset in this design, with a generated `.d.ts` for editors.
2. Styles are `.ts` `StyleSheet.create` objects with the named extensions in 5.1.
3. Layout is our own flex subset, `UGFlex`, behind a small layout interface so Yoga can replace it later. RN flexbox semantics where they matter; unsupported features are declared errors, not silent behaviour.
4. The prefix is `UG` in the source and is rewritten to the app's prefix at copy time. No macro aliases.
5. The 10-screen proof (P4) runs after P1 to P3, each phase merged only on the coordinator's word.

## Appendix A: three screens, both ways

Keys, labels and option names are placeholders that show the shape; the real keys are read from the controllers in P4. Both forms use the same element names and props: the TSX form is the JSX tree, and the JSON form is the same tree written as `{type, props, children}` nodes. In JSON, a string whose whole value is `{path}` is a binding, so `"{dto.addressText}"` is a binding and `"Plain text"` is text.

### A.1 Business Location (form, save guard, conditional map row, destructive row)

TSX subset:

```tsx
import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, TextInput, Map } from "uigen";
import { styles } from "../../styles/business";

export const contract: ScreenContract = {
  content: {addressText: "text", hasPoint: "bool", latitude: "double", longitude: "double", deleteShown: "bool"},
  load: {bridge: "loadWithCompletion", failed: {toast: {key: "Toast.CouldNotLoadBusinessSettings"}}},
  save: {bridge: "saveAddress", args: ["addressText", "latitude", "longitude", "hasPoint"],
    guard: {blankWhen: {text: "addressText", flag: "hasPoint"}, alert: {key: "BusinessLocationSetup.ErrorAddressEmpty.Text"}},
    success: "pop", failure: {toast: {key: "Toast.CouldNotSaveBusinessLocation"}}},
  derived: {deleteShown: {bridge: "deleteRowShownWithAddressText", args: ["addressText", "hasPoint"]}},
};

export default (
  <Screen title={{key: "Business.Location"}} rightItem={{title: {key: "Common.Save"}, onPress: actions.save, enabled: dto.canSave}}>
    <Section footer={{key: "BusinessLocationSetup.Text"}}>
      <TextInput value={dto.addressText} onChangeText={delegate.setAddressText} maxLength={96} style={styles.field} />
    </Section>
    <Section>
      <Cell title={{key: "BusinessLocationSetup.SetLocationOnMap"}} accessory="switch" value={dto.hasPoint} onValueChange={delegate.setPointOn} />
      <Map when={dto.hasPoint} height={160} latitude={dto.latitude} longitude={dto.longitude}
        onPress={{navigate: {to: "LocationPicker", params: {hasPoint: dto.hasPoint, latitude: dto.latitude, longitude: dto.longitude}, onResult: delegate.pickedLocation}}} />
    </Section>
    <Section when={dto.deleteShown}>
      <Cell title={{key: "BusinessLocationSetup.DeleteLocation"}} destructive onPress={delegate.clearLocation} />
    </Section>
  </Screen>
);
```

JSON with the same tree:

```json
{
  "contract": {
    "content": {"addressText": "text", "hasPoint": "bool", "latitude": "double", "longitude": "double", "deleteShown": "bool"},
    "load": {"bridge": "loadWithCompletion", "failed": {"toast": {"key": "Toast.CouldNotLoadBusinessSettings"}}},
    "save": {"bridge": "saveAddress", "args": ["addressText", "latitude", "longitude", "hasPoint"],
      "guard": {"blankWhen": {"text": "addressText", "flag": "hasPoint"}, "alert": {"key": "BusinessLocationSetup.ErrorAddressEmpty.Text"}},
      "success": "pop", "failure": {"toast": {"key": "Toast.CouldNotSaveBusinessLocation"}}},
    "derived": {"deleteShown": {"bridge": "deleteRowShownWithAddressText", "args": ["addressText", "hasPoint"]}}
  },
  "tree": {"type": "Screen", "props": {"title": {"key": "Business.Location"},
    "rightItem": {"title": {"key": "Common.Save"}, "onPress": "{actions.save}", "enabled": "{dto.canSave}"}}, "children": [
    {"type": "Section", "props": {"footer": {"key": "BusinessLocationSetup.Text"}}, "children": [
      {"type": "TextInput", "props": {"value": "{dto.addressText}", "onChangeText": "{delegate.setAddressText}", "maxLength": 96, "style": "{styles.field}"}}]},
    {"type": "Section", "children": [
      {"type": "Cell", "props": {"title": {"key": "BusinessLocationSetup.SetLocationOnMap"}, "accessory": "switch", "value": "{dto.hasPoint}", "onValueChange": "{delegate.setPointOn}"}},
      {"type": "Map", "props": {"when": "{dto.hasPoint}", "height": 160, "latitude": "{dto.latitude}", "longitude": "{dto.longitude}",
        "onPress": {"navigate": {"to": "LocationPicker", "params": {"hasPoint": "{dto.hasPoint}", "latitude": "{dto.latitude}", "longitude": "{dto.longitude}"}, "onResult": "{delegate.pickedLocation}"}}}}]},
    {"type": "Section", "props": {"when": "{dto.deleteShown}"}, "children": [
      {"type": "Cell", "props": {"title": {"key": "BusinessLocationSetup.DeleteLocation"}, "destructive": true, "onPress": "{delegate.clearLocation}"}}]}
  ]}
}
```

### A.2 Close Friends (list, selection, save, status footer)

TSX subset:

```tsx
import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Pressable, Text, Checkmark } from "uigen";
import { styles } from "../../styles/settings";

export const contract: ScreenContract = {
  content: {contacts: {list: "contact"}, selected: {list: "int64"}, captionText: "text"},
  item: {contact: {id: "int64", name: "text"}},
  load: {bridge: "loadWithCompletion", failed: {footer: {key: "CloseFriends.LoadFailedFooter"}}},
  select: {name: "chosen", multi: true, id: "contact.id", initial: "selected"},
  save: {bridge: "saveFriendIds", args: ["chosen"], success: "pop", failure: {toast: {key: "Toast.CouldNotSaveCloseFriends"}}},
};

export default (
  <Screen title={{key: "Story.Privacy.CategoryCloseFriends"}} rightItem={{title: {key: "Common.Done"}, onPress: actions.save, enabled: dto.canSave}}>
    <Section footer={dto.captionText}>
      <FlatList data={dto.contacts} keyExtractor="id">
        <Pressable style={styles.row} onPress={{select: true}}>
          <Text style={styles.rowTitle}>{item.name}</Text>
          <Checkmark checked={item.selected} />
        </Pressable>
      </FlatList>
    </Section>
  </Screen>
);
```

JSON with the same tree:

```json
{
  "contract": {
    "content": {"contacts": {"list": "contact"}, "selected": {"list": "int64"}, "captionText": "text"},
    "item": {"contact": {"id": "int64", "name": "text"}},
    "load": {"bridge": "loadWithCompletion", "failed": {"footer": {"key": "CloseFriends.LoadFailedFooter"}}},
    "select": {"name": "chosen", "multi": true, "id": "contact.id", "initial": "selected"},
    "save": {"bridge": "saveFriendIds", "args": ["chosen"], "success": "pop", "failure": {"toast": {"key": "Toast.CouldNotSaveCloseFriends"}}}
  },
  "tree": {"type": "Screen", "props": {"title": {"key": "Story.Privacy.CategoryCloseFriends"},
    "rightItem": {"title": {"key": "Common.Done"}, "onPress": "{actions.save}", "enabled": "{dto.canSave}"}}, "children": [
    {"type": "Section", "props": {"footer": "{dto.captionText}"}, "children": [
      {"type": "FlatList", "props": {"data": "{dto.contacts}", "keyExtractor": "id"}, "children": [
        {"type": "Pressable", "props": {"style": "{styles.row}", "onPress": {"select": true}}, "children": [
          {"type": "Text", "props": {"style": "{styles.rowTitle}"}, "children": ["{item.name}"]},
          {"type": "Checkmark", "props": {"checked": "{item.selected}"}}]}]}]}]}
}
```

### A.3 Story Settings (three counts, a choice sheet, a switch row with a setter, a picker with a result)

TSX subset:

```tsx
import type { ScreenContract } from "uigen";
import { Screen, Section, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {reactionSourceTitle: "text", exceptionCountText: "text", closeFriendsText: "text", hiddenCountText: "text", preloadOnMobile: "bool", preloadOnWifi: "bool"},
  load: {bridge: "loadWithCompletion", failed: {alert: {key: "Toast.CouldNotLoadStoryCounts"}}},
  choose: {reactionSource: {title: {key: "Notifications.Reactions.SheetTitleStories"},
    options: [{id: 0, title: {key: "PrivacySettings.LastSeenEverybody"}}, {id: 1, title: {key: "PrivacySettings.LastSeenContacts"}}, {id: 2, title: {key: "PrivacySettings.LastSeenNobody"}}],
    onSelect: "setReactionSource"}},
};

export default (
  <Screen title={{key: "Stories.StorySettings"}}>
    <Section header={{key: "Stories.Settings.Exceptions"}}>
      <Cell title={{key: "Stories.Settings.Reactions"}} value={dto.reactionSourceTitle} accessory="disclosure" onPress={{choose: "reactionSource"}} />
      <Cell title={{key: "Stories.Settings.CloseFriends"}} value={dto.closeFriendsText} accessory="disclosure" onPress={{navigate: {to: "CloseFriendsPicker", onResult: delegate.closeFriendsPicked}}} />
      <Cell title={{key: "Stories.Settings.Hidden"}} value={dto.hiddenCountText} accessory="disclosure" onPress={{navigate: {to: "HiddenStories"}}} />
      <Cell title={{key: "Stories.Settings.Exceptions"}} value={dto.exceptionCountText} accessory="disclosure" onPress={{navigate: {to: "StoryExceptions"}}} />
    </Section>
    <Section header={{key: "Stories.PreloadStories"}} footer={{key: "Stories.PreloadStoriesFooter"}}>
      <Cell title={{key: "Stories.Preload.Cellular"}} accessory="switch" value={dto.preloadOnMobile} onValueChange={delegate.setPreloadOnMobile} />
      <Cell title={{key: "Stories.Preload.Wifi"}} accessory="switch" value={dto.preloadOnWifi} onValueChange={delegate.setPreloadOnWifi} />
    </Section>
  </Screen>
);
```

JSON with the same tree:

```json
{
  "contract": {
    "content": {"reactionSourceTitle": "text", "exceptionCountText": "text", "closeFriendsText": "text", "hiddenCountText": "text", "preloadOnMobile": "bool", "preloadOnWifi": "bool"},
    "load": {"bridge": "loadWithCompletion", "failed": {"alert": {"key": "Toast.CouldNotLoadStoryCounts"}}},
    "choose": {"reactionSource": {"title": {"key": "Notifications.Reactions.SheetTitleStories"},
      "options": [{"id": 0, "title": {"key": "PrivacySettings.LastSeenEverybody"}}, {"id": 1, "title": {"key": "PrivacySettings.LastSeenContacts"}}, {"id": 2, "title": {"key": "PrivacySettings.LastSeenNobody"}}],
      "onSelect": "setReactionSource"}}
  },
  "tree": {"type": "Screen", "props": {"title": {"key": "Stories.StorySettings"}}, "children": [
    {"type": "Section", "props": {"header": {"key": "Stories.Settings.Exceptions"}}, "children": [
      {"type": "Cell", "props": {"title": {"key": "Stories.Settings.Reactions"}, "value": "{dto.reactionSourceTitle}", "accessory": "disclosure", "onPress": {"choose": "reactionSource"}}},
      {"type": "Cell", "props": {"title": {"key": "Stories.Settings.CloseFriends"}, "value": "{dto.closeFriendsText}", "accessory": "disclosure", "onPress": {"navigate": {"to": "CloseFriendsPicker", "onResult": "{delegate.closeFriendsPicked}"}}}},
      {"type": "Cell", "props": {"title": {"key": "Stories.Settings.Hidden"}, "value": "{dto.hiddenCountText}", "accessory": "disclosure", "onPress": {"navigate": {"to": "HiddenStories"}}}},
      {"type": "Cell", "props": {"title": {"key": "Stories.Settings.Exceptions"}, "value": "{dto.exceptionCountText}", "accessory": "disclosure", "onPress": {"navigate": {"to": "StoryExceptions"}}}}]},
    {"type": "Section", "props": {"header": {"key": "Stories.PreloadStories"}, "footer": {"key": "Stories.PreloadStoriesFooter"}}, "children": [
      {"type": "Cell", "props": {"title": {"key": "Stories.Preload.Cellular"}, "accessory": "switch", "value": "{dto.preloadOnMobile}", "onValueChange": "{delegate.setPreloadOnMobile}"}},
      {"type": "Cell", "props": {"title": {"key": "Stories.Preload.Wifi"}, "accessory": "switch", "value": "{dto.preloadOnWifi}", "onValueChange": "{delegate.setPreloadOnWifi}"}}]}
  ]}
}
```

Measured with an awk count of the code blocks above: the three TSX blocks total 77 lines and 14,625 characters; the three JSON blocks total 56 lines and 19,983 characters. The JSON has fewer lines because each node sits on one line, but it is about 37% more characters, since every key and binding is a quoted string. The TSX form is also the one an editor checks against the `.d.ts`; the JSON form is not checked by any editor unless a JSON schema is written for it.

## Appendix B: generated declarations (excerpt)

```ts
declare module "uigen" {
  export interface ViewProps { style?: ViewStyle | ViewStyle[]; when?: boolean; children?: ReactNode }
  export interface PressableProps extends ViewProps { onPress?: PressEvent }
  export type PressEvent = ActionRef | SelectAction | NavigateAction | ChooseAction | AlertAction;
  export function Pressable(props: PressableProps): JSX.Element;
}

export interface ContactItem { id: number; name: string }
export interface CloseFriendsDto { contacts: ContactItem[]; selected: number[]; captionText: string; canSave: boolean }
export interface CloseFriendsBridge { loadWithCompletion(): LoadResult<CloseFriendsDto>; saveFriendIds(ids: number[]): SaveResult }

declare const dto: CloseFriendsDto;
declare const delegate: CloseFriendsBridge;
declare const actions: { save: ActionRef };
declare const item: ContactItem & { selected: boolean };
```

The excerpt illustrates what the generator would emit for the Close Friends contract (it is not generated yet); the same catalog and contract feed the Lua checker.

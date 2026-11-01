# uigen: a generic UI generator for iOS 6 apps

Status: approved at the go; built in phases P1 to P3 (section 12), where P3 is the styles, PNG, emitter and registry part and the layout part (section 6) waits for the Revenant Yoga package; the mapper add-on P3b (section 10) is a documented option, not built; the 10-screen proof (P4) follows P3 and the layout part. Measurements come from the worktree `screenspec2` at main `6e6eee2b`, read in the session that wrote this revision; each measured value names its file and lines. "Estimate" marks a projection, not a measurement. Code lines are `.h` plus `.m` unless stated otherwise; spec lines are file lines.

## 0. Summary

- uigen generates native iOS 6 UIKit code at build time from data. Nothing runs as script and no JavaScript engine ships in the app.
- The data uses React Native and React names where they exist: spec files are a static subset of TSX (JSX with literal props, no code); styles are `StyleSheet.create` objects in `.ts` files, with a small set of named extensions (states, scale variants, slot styles, path values).
- One parser (about 450 Lua lines, estimate) reads both kinds of file, and it refuses anything outside the subset with a line and column. TypeScript and editors see the same types, from a generated `.d.ts`.
- Layout: Yoga, React Native's flexbox engine, behind a layout interface; we write no layout engine (section 6). Yoga is 11,789 source lines (19 `.cpp`, 59 headers, tests excluded) and about 96 KB of armv7 `__text`, measured in the paseo-app reference copy. Its package in Revenant is pending.
- Appearance lives only in style files. Hand-written Objective-C carries no look; the per-chat bubble colour is a runtime override of a token, not code.
- Custom components (chat bubble, media viewer, CGContext icons) are plugins: an ObjC class registered by name with a catalog entry that lists properties, events and style slots.
- Hand code per screen is one bridge: it calls the app's library, maps library models to UI DTOs and performs business actions. It holds no UIKit, no navigation and no knowledge of the caller.
- With a binding (section 16), the hand code is a subclass of a generated delegate base: hooks for business rules, and pure converters over library types. The generation layer is laid out for extraction as a repository (section 17).
- Accounting is unchanged: marginal per screen = bridge lines after − controller and data-source lines before + spec lines after − before. One-time cost is new lines in `uigen/` and app glue. The stop rule reads the marginal average only.

## 1. Boundary

uigen knows nothing about the app: no TDLib, no TGClient, no `TG`/`TD` names, no Telegram look. The app supplies a configuration, screen files, style files, plugins and bridges. A bridge is hand-written code that calls the app's own library, maps library models to UI DTOs and performs business actions. It contains no UIKit and no navigation, and it does not know which screen called it.

## 2. Layout

```
uigen/                          generic; extractable as is
  spec/*.lua                    reader, checker, .d.ts emitter (xmake runs their selftests)
  generator/*.lua               prefix rewrite at copy time
  schema/catalog.json           component kinds: props, value types, events, style slots, children
  runtime/UG*.{h,m}             iOS 6 kit: table, cells, text, image, buttons, switch, Yoga frame applier, path drawing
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
| `flex*`, `padding*`, `margin*`, `width`, `height`, `position` | Yoga, with RN semantics (section 6) | refusals listed in section 6 |
| `path` | `CGPath` in a `drawRect:` or a cached `UIImage` | colours come from tokens |

Hairlines: the kit computes the device hairline from the screen scale; the sample's hairlines are colours, not widths, so the width rule is not needed for the examples.

### 5.3 Tokens and runtime overrides

Tokens are resolved when the generator runs. The only runtime change of appearance is an explicit override: a token marked `overridable` may be replaced at runtime by the bridge. The sample has one such case: `TGBubbleCellBase.m` line 195 uses `TGActiveChatThemeBubbleMineColour(item.chatId) ?: [theme bubbleMineColour]`, so a per-chat colour overrides the outgoing bubble token. Any other runtime colour is a bug in the app, not a style.

### 5.4 From styles to code

The generator reads `styles/*.ts` with the same parser, resolves tokens, states, cascade and scale variants for every (component kind, style reference, state, scale) the specs use, and emits `UGStyles.h` and `UGStyles.m`: `static const` records per resolved entry, colours as `uint32_t` RGBA, fonts as enum plus size, images as resource names with caps, paths as generated `CGPath` calls. The runtime never parses text. Resolution errors (unknown token, unknown style, unknown property, a value of the wrong type, a missing image asset) are build errors with file and line.

Implementation notes (P3, `spec/styles.lua`). A `capLeft` number is the legacy cap form: the runtime applies it as `stretchableImageWithLeftCapWidth:N topCapHeight:0`, which is the form of every plate-button call site in `TGIcons.m` (116 sites, topCapHeight always 0). A `capLeft` percentage is resolved at build time as `floor(points x pct / 100)`, where points is the pixel width of the `@2x` asset divided by its scale; that matches the app's `(int)(rawDone.size.width / 2)`. `capInsets` is the four-cap form. Colours pack as `0xRRGGBBAA`: `#rrggbb` is opaque, `rgba` alpha from 0 to 1 becomes `round(a x 255)`, and `rgb` takes 0 to 1 floats. An overridable token gets one id, `UGStyleOverride_<token name>`, which its entries carry. Variant symbols are `UGStyle_<style>_<state>_<1x|2x>` with `UGStyleEntries_` arrays; a variant with no entries is `{NULL, 0}`. Enum constants are `UGStyleEnum_<enum>_<option>`, with `-` replaced by `_`. A path emits `UGStylePath_<name>()`, which returns a +1 `CGPathRef` that the caller releases; only the absolute commands M, L, C, Z, H and V are accepted. `compile_styles` returns nil and the error list when any error exists, so the emitters only see valid styles. The emitted C is checked with `clang -fsyntax-only -Wall -Werror` on sample output; that check is not in `xmake check`, and nothing is linked or run on a device.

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

## 6. Layout: Yoga behind a layout interface

Decision (coordinator, 2026-10-31): layout is Yoga, React Native's flexbox engine. This reverses the first revision, which chose our own subset engine, `UGFlex`. We write no layout engine. We write three small things: a layout interface, an adapter that builds a Yoga tree from the spec's style objects, and a frame applier that copies Yoga's computed frames to views. The interface keeps the engine replaceable.

Why Yoga: it is the engine RN itself uses, so RN flexbox semantics come with it. A hand-written subset would have to be checked against RN case by case, and the owner's rule is to cut hand-written code maximally. Reported by the paseo-app worker, not re-run in this worktree: Yoga's sources compile for armv7 iOS 6 with zero warnings, and its 21-check layout test passes on host. Style objects are plain data, resolved at build time. RN's own component views are the reference for how props map to UIKit.

Our code (new lines, estimates):

- `UGLayout` protocol: set a node's style, add a child, calculate at a size, read a frame. About 40 lines.
- Yoga adapter: builds nodes through Yoga's C API. `YGNodeNew` is declared with `YG_EXPORT` in `yoga/YGNode.h`, so the adapter is plain Objective-C. About 200 lines.
- Frame applier: copies Yoga's computed left, top, width and height to `UIView` frames. About 60 lines.
- Host tests for the adapter and the applier, in `host-tests`. About 120 lines.

Layout total: about 420 new lines. The first revision's estimate was 700 to 900 lines plus 300 test lines.

Properties: the spec accepts the RN layout properties and passes them to Yoga, which applies RN semantics. Refused, because they have no iOS 6 meaning or the kit cannot render them:

- `elevation`: Android only.
- `direction` (RTL): not used by the 10-screen sample; refused until a screen needs it.
- `overflow` other than `hidden`.

`gap`, `aspectRatio` and `flexWrap` are accepted if the pinned Yoga has them. The P3 spike checks that; the setters for `gap` and `aspectRatio` are in `yoga/YGNodeStyle.h` in the reference copy.

Costs of Yoga, measured in the paseo-app reference copy (read-only; the build does not use it):

- Source size: 19 non-test `.cpp` files, 59 non-test headers, 11,789 lines of `.cpp` and `.h` together (6,183 in `.cpp`), in `paseo-app/build/ref/paseo/node_modules/react-native/ReactCommon/yoga`.
- Code size: 19 armv7 objects, 181,220 bytes in total, in `paseo-app/build/.objs/rn-yoga/iphoneos/armv7`. `size -m` sums the `(__TEXT, __text)` sections to 96,358 bytes. An earlier figure of 100,967 bytes came from a different command and is not reproduced; both are about 100 KB. The `__data` total was not re-measured.
- Standard library: only C and C++ standard headers, plus one `<android/log.h>` include that needs a platform guard (to confirm in the P3 spike). None of `std::optional`, `std::variant`, `if constexpr`, `std::string_view` or `std::span` appears in its sources, so C++17 is enough for the library. RN compiles it with `-std=c++20` (`paseo-app/docs/RN-MODULES.md` line 138).
- C++ in the app: C++ with libc++ already builds for iOS in this repo (`xmake.lua` lines 190 and 225 with `-std=c++17`, line 445 with `-std=c++20`, from the earlier measurement). The link-time dependency is not new. The adapter itself is Objective-C.
- Build time: not measured.
- Armv7 build and tests: reported by the paseo-app worker (zero warnings; 21 checks pass on host). Not re-run here.
- Source of the package: no Yoga package exists in Revenant yet. The coordinator has asked Revenant to package Yoga for armv7 iOS 6. Until that package exists, the layout part of P3 does not start (the rest of P3 does not depend on it), and this design does not vendor the copy from paseo-app.
- Version: the Yoga version follows the pinned RN version; the package revision carries the pin.
- License: to be checked when the package is made; not checked here.
- Fallback: if the package cannot be built for armv7 iOS 6, the layout interface stays and the engine behind it changes. The fallback is the subset engine of the first revision, estimated at 700 to 900 lines plus 300 test lines. That is the hand-written code this decision avoids.

### Related approaches

- Keep React at run time, and replace RN's Fabric renderer with a thin UIKit mounter driven by Yoga. A typical RN app is state-driven rather than static: hooks, react-query, zustand and reanimated carry its screens' state. Compiling an arbitrary RN app's UI ahead of time is therefore a research project. The mounter variant is the cheaper future path, but it needs a JavaScript engine in the app, which section 0 rules out for v1.
- Compiling arbitrary RN apps statically: not attempted, for the reason above.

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
| `elevation` | Android only | refused |
| `direction` (RTL), `overflow` other than `hidden` | not in the sample; not in the kit | refused until a screen needs them |
| `gap`, `aspectRatio`, `flexWrap` | Yoga | passed to Yoga if the pinned version has them (P3 spike) |

Extensions in the catalog that are not RN names: `Screen`, `Section`, `Cell`, `Checkmark`, `Map`, `Bubble` (through a plugin).

## 8. Plugins

A plugin is a hand-written ObjC class for a component the kit cannot draw. It sits in the app, outside `uigen/`, and is registered by name.

- Catalog entry (in `app.json`): `{"kind": "Bubble", "class": "TGBubbleView", "props": {"outgoing": "bool", "tailPath": "path", "tailStyle": "style", "text": "text"}, "events": ["onLongPress"], "slots": ["tail"], "children": "none"}`.
- Interface: the class conforms to `UGComponent`, with four required selectors: `+ (instancetype)newWithProps:(UGProps *)props;`, `- (void)applyStyles:(UGStyleSet *)styles;`, `- (CGSize)sizeThatFits:(CGSize)size;`, `- (void)setEvent:(NSString *)name handler:(void (^)(id payload))handler;`. Drawing is `drawRect:` or a cached image from `UGPath`.
- The generator writes the registry (kind to class), checks at build time that each required selector is implemented (the same check as bridges, section 9), and gives the plugin's props and events the same type checking as kit components.
- A plugin receives its look as resolved style values and draws geometry only. The bubble plugin reads the tail path and colours from the style; the colours come from tokens, not from constants in the plugin.

Implementation (P3, `spec/registry.lua`). The registry file is `{"plugins": [...]}`. Each entry needs all six keys (`kind`, `class`, `props`, `events`, `slots`, `children`) and no others. An event `onX` becomes a prop of type `event:none`; a slot `s` needs a prop `sStyle` of type `style`; a kind may not repeat or name a catalog kind; prop types and children go through the checker's catalog rules, and the checker reads the registry's kinds as catalog kinds. `emit_registry_source` writes `UGPluginClassForKind(NSString *kind)`, which returns `[Class class]` for each kind, or nil. `missing_selectors(source, prefix)` checks that a class's `.m` defines each of the four selectors. A definition is the signature followed by `{`, so a declaration does not count. The names are renamed from `UG` to the app's prefix first, as the copy does. The check is text based and is wired in P4, when the generator reads the plugin sources.

## 9. Generated code and the bridge contract

For each screen the generator writes:

- `<P><Name>Content`: the DTO, typed.
- `<P><Name>Bridge`: the protocol. Its members are the contract's bridge methods plus every `delegate.` reference in the tree. Selectors and parameter types come from the contract. Every member is required.
- `<P><Name>Controller`: the UIKit controller on the kit's table controller. It owns the states, the selection, navigation and alerts, and calls only the protocol.
- The view tree, emitted as the table build function and the Yoga layout.

A missing bridge method is a check-time error: the generator reads each bridge's `@implementation` and fails on a missing selector. `-Werror=protocol` makes the compiler agree.

## 10. Mapper add-on

Status: a documented option, not built. It is not part of P3. The coordinator decided on 2026-10-31 to keep it as a documented option and revisit it when screens are converted (P4 and P5). The first revision kept mapping hand-written, on the accounting that a generated mapper moves the same copy lines into the spec. The owner asked for the add-on, so this section specifies it and measures what it moves and what it adds.

The mapper generates the functions that turn library models (TDLib objects in this app) into UI DTOs, at build time, so a bridge holds no field-to-field copies. It follows MapStruct's contract: a declarative mapping per target, checked at generation time, named converters for logic, no defaults.

### 10.1 Existing tools (searched during P2, none fits)

Web search, standard mode. The results are as the search reported them; the URLs were not reopened for this section.

- MappableObjectGenerator (werner77): model and mapping code from XSD or JSON Schema, BMRestKit mapping for Objective-C. It generates models from schemas, not mappings between existing types. https://www.github.com/werner77/MappableObjectGenerator
- Sourcery (ggrell): templates over Swift source metadata. Its templates would have to be written for Objective-C, and nothing in it checks targets. https://github.com/ggrell/Sourcery
- AutoMap (Swift package): Swift macros, Swift 5.9 and later, one-to-one initializers, transforms by hand. The iOS 6 toolchain cannot run it. https://swiftpackageregistry.com/0xkalinowski/AutoMap
- SwiftMapping (.NET): a Roslyn source generator. A design reference only. https://github.com/armanbul/SwiftMapping
- objc-crust: Mantle models from JSON schema, schema-driven. https://www.rubydoc.info/gems/objc-crust
- Clang ObjCMT: source rewriting, no mapping generation. https://llvm.googlesource.com/clang/+/refs/heads/release_39/lib/ARCMigrate/ObjCMT.cpp

The schema-driven tools cannot check a target against a library's real types. The tools that check types at compile time need Swift macros or .NET, which the iOS 6 build does not use. So the add-on is ours. Its library types come from an adapter, so the core stays library-agnostic.

### 10.2 Inputs

- Mapping spec: the TSX subset, read by the literal grammar of the screen reader (`parse_literal`, section 3). It is a module with `export const mapping: MappingSpec = {...};`, no default export and no JSX. The positions, refusals and imports are the reader's. `MappingSpec` comes from a generated `uigen-mapper.d.ts`.
- Source descriptors: JSON written by the adapter plug-in, one entry per source type: `struct` (fields with kinds), `union` (constructors with their fields) and `enum`. Field kinds: `int32`, `int53`, `int64`, `double`, `bool`, `string`, a named object (nullable, since TDLib object fields can be absent) and a list. The core reads only this JSON, never a TD name.
- Telegram adapter: builds the JSON from `tdlib/td_api.tl` with `schema.parse`, the call that `tools/tdlib/repository.lua` (line 289) and `tools/tdlib/fixtures.lua` (line 216) already make. `int53` occurs 872 times in that file, so it is a scalar kind.
- Target DTOs: the `content` and `item` declarations of the screen contract (section 4).
- Converters: `converters.json`, with name, inputs, outputs in order, `accepts` (`"nil"` where a nil input is allowed, together with the value that nil gives) and the C function name. The app implements them. The generator compares each declared signature in the implementation header with the catalog.
- Bridge context: a `context` block in the spec. The generator declares a context class from it and the bridge fills it. The mapper reads no state; a converter takes only its declared inputs.

### 10.3 Two mappings from this app

Mapping A: `TDUser` to the profile header. The target is `TGTableProfileHeaderData` (`name`, `status`, `avatar`; `src/Views/TGTableProfileHeaderData.h`). The source is `user` in `tdlib/td_api.tl` line 2403. Its `status` is `UserStatus`, with six constructors (lines 6407 to 6422), and `profile_photo` can be absent.

```ts
import type { MappingSpec } from "uigen-mapper";

export const mapping: MappingSpec = {
  target: "ProfileHeader",
  sources: {
    user: "User",
    context: {avatarCache: "object"},
  },
  fields: {
    name: {from: ["user.firstName", "user.lastName"], via: "fullName"},
    status: {from: "user.status", via: "presenceText"},
    avatar: {from: ["user.profilePhoto", "context.avatarCache"], nullable: true, via: "avatarImage"},
  },
  unmapped: "error",
};
```

Measured: no code in `src/` creates `TGTableProfileHeaderData`. A grep for the class finds only its own two files and the cast in `src/Views/TGTableProfileHeaderCell.m` line 67. So the hand lines this mapping removes are 0. It still exercises the union check (10.4, item 6) and the nullable check (item 5), which the chat row alone does not.

Mapping B: `TDChat` to the chat row. The target is `TGChatListRowData`. The fields are the ones that `dataForChat:search:` (`src/Screens/ChatList/TGChatListDataSource+Rows.m` lines 84 to 151) and `TGChatListApplyPreview` (lines 27 to 65) assign: 29 in the first function and 5 outputs of the second, which the spec gives as one converter with five outputs. The context values are the client and controller calls those functions make. The last message is `chat.lastMessage`; there is no separate message argument.

```ts
import type { MappingSpec } from "uigen-mapper";

export const mapping: MappingSpec = {
  target: "ChatRow",
  sources: {
    chat: "Chat",
    context: {
      search: "bool",
      plain: "bool",
      controller: "object",
      savedChatId: "int64",
      secretChatId: "int64",
      chatUnreadFlag: "bool",
      online: "bool",
      muted: "bool",
      premium: "bool",
      credibility: "object",
      folderTag: "object",
      avatarPhoto: "object",
      multiSelecting: "bool",
      selected: "bool",
      swipeActions: "object",
      actionPhrase: "string",
      handshakeText: "string",
      previewLine: "string",
      searchResults: "bool",
    },
  },
  fields: {
    controller: {from: "context.controller"},
    chatId: {from: "chat.identifier"},
    chat: {from: "chat"},
    title: {from: ["chat", "context.savedChatId"], via: "chatTitle"},
    secretTitle: {from: ["context.search", "chat.identifier", "context.secretChatId"], via: "secretTitleShown"},
    date: {from: "chat.lastMessage", nullable: true, via: "chatDateParts", fills: ["dateText", "dateSuffix", "dateBold"]},
    unread: {from: "chat.unreadCount"},
    markedUnread: {from: ["chat.unreadCount", "context.chatUnreadFlag"], via: "markedUnread"},
    mention: {from: "chat.unreadMentionCount", via: "isPositive"},
    reaction: {from: "chat.unreadReactionCount", via: "isPositive"},
    pinned: {from: "chat", via: "isPinnedInMain"},
    online: {from: "context.online"},
    outgoing: {from: ["chat", "chat.lastMessage", "context.savedChatId"], nullable: true, via: "outgoingState", fills: ["outgoing", "pending", "failed"]},
    outgoingRead: {from: ["chat", "chat.lastMessage"], nullable: true, via: "outgoingRead"},
    muted: {from: "context.muted"},
    group: {from: "chat", via: "isGroup"},
    premium: {from: "context.premium"},
    credibilityText: {from: "context.credibility", via: "credibilityMark"},
    credibilityWarning: {from: "context.credibility", via: "credibilityIsWarning"},
    folderTag: {from: "context.folderTag", nullable: true, via: "folderTagTitle", fills: ["folderTagText", "folderTagColour"]},
    avatar: {from: "context.avatarPhoto"},
    multiSelecting: {from: "context.multiSelecting"},
    selected: {from: "context.selected"},
    swipeActions: {from: "context.swipeActions"},
    preview: {from: ["chat", "context.actionPhrase", "context.handshakeText", "context.previewLine", "context.searchResults", "context.plain"], via: "chatPreview", fills: ["previewText", "authorText", "previewAccented", "previewTyping", "draft"]},
  },
  unmapped: "error",
};
```

This spec has 19 context values, 25 field entries and 34 target fields (counting each `fills` output). The `date` entry is the case the rule in 10.4 item 5 exists for. Line 101 of the current file reads `last.date` with no nil check on that line. The spec forces the nil case to be declared in the converter. If the current code gives a value for a chat with no last message, the mapping changes that behaviour, and the change is reported in the migration.

Generated signatures (the prefix is the app's, passed to the generator as in section 2; the context classes are declared from the `context` blocks):

```objc
TGTableProfileHeaderData *TGMapProfileHeaderFromUser(TDUser *user, TGProfileHeaderContext *context);
TGChatListRowData *TGMapChatRowFromChat(TDChat *chat, TGChatRowContext *context);
```

For a nullable source, the generator emits a guard that calls the converter's declared nil result instead of reading from nil. The chat's date becomes:

```objc
NSString *dateSuffix = nil;
BOOL dateBold = NO;
NSString *dateText = chat.lastMessage
	? TGChatDateParts((double)chat.lastMessage.date, &dateSuffix, &dateBold)
	: TGChatDateMissing(&dateSuffix, &dateBold);
```

`TGChatDateMissing` is a catalog converter with `accepts: "nil"`; it has to be written by hand, with its value stated.

### 10.4 Checks at generation time (each is an error)

1. A source path that is not in the descriptor (`user.firstNme`).
2. A target field with no mapping and not listed in `ignored`. `unmapped: "error"` is the only policy; there is no default value.
3. A type mismatch with no converter (`int53` to `NSString`).
4. A converter that is not in the catalog, or whose declared signature in the implementation header differs from the catalog's arity or types.
5. A nullable source (an object field) used without `nullable: true` and without a converter that accepts nil (`accepts: "nil"` in the catalog).
6. A union whose constructors are not all listed in `table`, or a listed constructor the union does not have.
7. A list source with no `each` mapping and no converter; the element type is checked.
8. A nested `mapping` that does not exist, or whose target does not match the field.
9. A multi-output converter whose `fills` count or types differ from its outputs.
10. Duplicate target fields or duplicate mapping names.

MapStruct to this design: `@Mapping(target, source)` is `fields`; `unmappedTargetPolicy = ERROR` is `unmapped: "error"`; `@Mapping(expression)` is `via`; `uses` is the converter catalog; `@IterableMapping` is `each`; `@ValueMapping` is `table`; the null-value strategy is replaced by the explicit `nullable` flag, because nothing defaults.

### 10.5 Testing

Generated mappers are written to `build/generated/mappers/` (never committed), compiled into the app and into `host-tests`, and tested there with fixture TD objects. Every check in 10.4 has a negative selftest in `uigen/tests/`, and the two mappings above have positive fixtures. The generator is host-testable, so no device run is needed for the mapping logic.

### 10.6 Accounting and estimate

Marginal per mapping = (spec lines + app lines after) − (hand lines before). Converters are app code that stays; they are counted in "app lines after", not as removed.

| Mapping | Hand lines before (measured) | Spec lines (estimate) | App lines after (estimate) | Marginal (estimate) |
|---|---:|---:|---:|---:|
| A, TDUser to profile header | 0 (no creator in `src/`) | about 14 | about 3 (context fill) | about +17 |
| B, TDChat to chat row | 107 (`dataForChat:search:` 68 lines; `TGChatListApplyPreview` 39 lines) | about 55 (19 context, 25 field entries, headers) | about 108 (context builder 23, context class 22, converter wrappers 24, preview converter 39 moved from the hand code) | about +56 |

The sum for both is about +73. The add-on does not remove hand lines for these two mappings. It adds them: a spec line restates each field, and the context class restates each context value. What it adds in return is the checks in 10.4, and the one place where a field's mapping is written.

Absorbable hand mapping across the derivation and presentation files:

- Measured in one file only: `TGChatListDataSource+Rows.m` has 151 lines, 46 `data.x =` assignments, and 13 of them are plain copies of a variable or a property.
- Derivation files (46 files, 3,035 `.m` lines and 510 `.h` lines, measured with `wc` over `*Derivation*`) and `TGMessagePresentation.m` (689 lines) were not counted for copies. Extrapolating the copy share of that one file (about 9%) gives 5% to 10% of 3,724 `.m` lines, about 190 to 370 lines, as the gross wiring. This is an estimate from one file, not a measurement.
- Net saving from the gross wiring is about 0. A spec line replaces a copy line one for one. A block of several hand lines that becomes one `via` reference keeps its body, which moves into a converter. So the mapper saves lines only where a field's mapping is a single call and the spec line is shorter than the hand line it replaces, which these two mappings do not show.

One-time estimate for P3b (new lines): spec loader and descriptor model 300, checks 170, Objective-C emitter 220, converter catalog and header check 90, selftests with fixtures 260, Telegram adapter over the schema 120, catalog and the two specs 110. Total about 1,270 new lines: about 1,040 in `uigen/` and about 230 app glue. No lines move in P3b.

Decision for the owner, not taken here: the add-on pays only if the mapping wiring of the migrated screens is larger than its own cost. The two mappings here show about +73 lines against about 1,270 one-time. The recommendation is to build P3b only if the owner values the checks at that price. Otherwise P4 proceeds with hand mapping, and each bridge keeps its copies, with the bridge's own tests covering them.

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
| P3 styles (layout deferred) | `.ts` style reader (`parse_styles`), tokens with overridable colours, states and `@2x` variants, slots, `capLeft` and `capInsets` from PNG sizes (`spec/png.lua`), path commands, style-to-code emitter (`spec/styles.lua`), plugin registry (`spec/registry.lua`), `UGStyleTypes.h`. The layout part (section 6) is not in P3; it waits for the Revenant Yoga package | 1,225 measured at commit: 1,167 in new files, 58 added in existing files (reader 44, checker 11, xmake 2, dts 1; the checker and dts changes each replace one line). The layout part, about 420, is added when it starts | Stop if the emitted C fails `clang -fsyntax-only -Wall -Werror`, or a P3 selftest fails. The layout part starts only when the Yoga package builds for armv7 iOS 6 |
| P3b mapper add-on (documented option) | Section 10: mapping spec, checks, emitter, Telegram adapter, the two mappings, selftests | 1,270 if built | Not built in P3. Revisit when screens are converted (P4 and P5). If built: stop if a check in 10.4 has no negative selftest, or if the generated mappers cannot be host-tested with fixture objects. Built only on the owner's word, with the accounting in 10.6 at hand |
| P4 sample of 10 | Contract, view tree, bridge, deletion, per screen | measured per screen | After the first 5 screens: stop if the average marginal is 0 or more |
| P5 remaining screens | Batches of 10 | none | Stop if the marginal average over all migrated screens is 0 or more |
| P6 extraction | `uigen/` moves to its own repository; the app vendors it through a manifest with an identity check | 100 | Stop if the app build needs a file that is not in the manifest |

Estimated one-time cost: P1, P2 and P6 are about 1,800 new lines. P3 without the layout part is 1,225 new lines, measured at its commit; the layout part (about 420, section 6) is added when the Yoga package lands. P3b's about 1,270 new lines are a documented option and are not counted. Moved lines (about 6,000 kit and generator lines) are reported separately.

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

### 13.1 Backlog: Saved Messages Tags (not migrated, not in the sample count)

Saved Messages Tags (`src/Screens/Chat/TGSavedMessagesTagsViewController.m`, its cell and data files, 716 lines with the filter controller) is recorded here as the next-phase backlog. It is not migrated in the sample, and the five-screen sample does not count it. The coordinator decided this on 2026-11-01.

Features it needs that the first five screens do not have:

- Plugin components: a tag glyph that can be a custom emoji (the cell draws `TGSavedMessagesTagData` glyph, or a custom emoji image when the glyph is an id), and a count badge. Both draw with app code and belong in app plugins (section 8), not in `uigen/runtime`.
- Notification observers: the controller observes `TGSavedMessagesTagsDidChange` and `TGCustomEmojiImagesDidChange` and reloads on each. The contract needs a declared observer that maps to a bridge method and a reload, with removal on dealloc generated.
- Action sheet with choice ids: each tag row opens a sheet with `show` (filter by tag), `rename`, and `cancel` (the cancel type). The sheet is a declared choice with ids, sent to the bridge; the bridge decides what to do with each id.
- Text prompt with a limit: rename uses a plain-text alert (`UIAlertViewStylePlainTextInput`) with a twelve-character limit. This is a declared prompt with a title, a limit, and a save and cancel pair, mapped to a bridge call with the typed text.
- Premium alert: a non-premium user who creates a tag gets a premium alert. This is a declared alert with a bridge-decided condition, not a spec condition.
- Navigation with params: the filter controller (`TGSavedMessagesTagFilterViewController`) takes the chosen tag as a param and returns nothing, so it needs the param form already in the sample, not a new feature.

Until these exist, the Saved Messages Tags controller stays hand-written. Its marginal cannot be measured yet.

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
3. Layout is Yoga, React Native's flexbox engine, behind a layout interface (section 6). Revised on 2026-10-31: the first choice, our own subset engine `UGFlex`, is withdrawn. Unsupported properties are declared errors, not silent behaviour.
4. The prefix is `UG` in the source and is rewritten to the app's prefix at copy time. No macro aliases.
5. The 10-screen proof (P4) runs after P1 to P3, each phase merged only on the coordinator's word.
6. The mapper add-on (section 10) is a documented option, not built. The coordinator decided on 2026-10-31 not to build it now and to revisit it when screens are converted. The accounting in 10.6, about +73 lines for the two mappings against about 1,270 one-time, stands.

## 16. Binding layer: library calls and field maps

Status: built as a prototype on Business Location, Similar Bots and Close Friends (commits 6222d21b, 2b0053a3 and a36e2e86). Section 16.11 says what does not bind, 16.12 has the measurements, and 16.14 lists every place the built code differs from this text. Where they differ, the built code is right.

### 16.1 The job

A bridge does three things. It calls the library, copies library fields into DTO fields and keeps the screen's state, and it applies business rules. The first two are the same on every screen and are where drift happens: a renamed library field breaks a bridge only when the code runs. The third is what a developer writes. The binding layer generates the first two from a file that is checked against both sides at build time, and leaves the third as hooks.

### 16.2 Java and OpenAPI terms

The owner's model is the OpenAPI generator's delegate pattern. The mapping:

| Java / OpenAPI term | This design |
|---|---|
| OpenAPI spec | screen spec (3, 4) and binding (16.3) |
| controller | generated UI controller `<Prefix><Name>Controller` |
| request and response DTOs | UI DTOs (`content`, `item`) and the library's typed answers |
| `XApiDelegate` with a 501 default | `<Prefix><Name>BridgeBase`: every delegate method exists, unbound or unoverridden hooks raise (16.6) |
| repository | the generated sender, called through the accessor template (16.7) |
| MapStruct mapper | `map`, `input` and converters, under the rules of section 10.4 |
| service with business logic | hook overrides in the hand subclass |
| MockMvc with a mocked repository | host test against a generated fake (16.10) |

Only the delegate's logic is written by hand. The developer writes no UI code and no library plumbing.

### 16.3 Binding file format

A binding is `screens/<area>/<name>.bind.ts`, TS-data read by the same literal reader as the screen (section 3.2): one `export const binding: ScreenBinding = {...};`, no code. Paths are checked (16.5), never guessed. A reference is one of these roots:

- `args.<name>`: a delegate argument, named as in the generated protocol.
- `state.<name>` or `content.<name>`: a field the generated base keeps (a content field, or a hidden state field declared in the binding).
- `session.<name>`: a value that the subclass supplies through a hook.
- `<stepId>.<path>`: a response from an earlier step in the same method.
- a literal: number, string, boolean or null.

| Form | Meaning | Prototype |
|---|---|---|
| `steps: [{call: "op", id: "x", input: {...}}]` | one service operation; its response is `x` | yes |
| `{each: "x.userIds", call: "op", id: "users", input: {userId: "element"}, cache: "hook"}` | fan-out: one call per element, results in input order; the first error fails the step; `cache` names an override hook that returns a stored value or nil, and several steps may name one hook | yes |
| `map: [{from: "x.path", via: "Fn", to: ["content.f", ...]}]` | copy a response path to fields; `via` names a converter; several `to` names are the outputs of one converter | yes |
| `input: {field: {via: "Fn", from: [...]}}` | a converter builds one request field from several sources | yes |
| `assign: {"content.f": "args.v", "state.g": 0}` | local state, no call | yes |
| `toggle: {list: "content.items", key: "userId", arg: "userId", field: "selected"}` | flip a boolean on the list row whose key matches an argument | yes |
| `hook: true` | implemented by the subclass; required | yes |
| `errors: {FLOOD: {toast: ...}}` | map service error kinds to UI failure states | no: every error reaches the delegate's failure path |
| `pages: {cursor: ...}` | cursor pagination of a list load | no |
| `observe: {notification: "...", reload: true}` | observer that reloads the screen (backlog 13.1) | no |

Converters are declared in the same file and named by their C function, so no name is renamed between the binding and the code:

```ts
converters: {
  TGBusinessLocationInput: {header: "TGBusinessDerivation.h", in: ["string", "double", "double", "bool"], out: ["TDBusinessLocation"]},
}
```

uibind checks that the header declares the function with the declared number of inputs and outputs, by reading the declaration text. It is not a C parser. The C compiler checks the types when the generated code calls the function.

### 16.4 The seam

The seam is a JSON file (JSON is inside the literal grammar, so the same reader reads it). It names the types and the operations that a binding may call:

```json
{
  "service": "tdlib",
  "types": {
    "GeoPoint": {"latitude": "double", "longitude": "double"},
    "BusinessLocation": {"address": "string?", "location": "GeoPoint?"},
    "BusinessInfo": {"location": "BusinessLocation?"},
    "UserFullInfo": {"businessInfo": "BusinessInfo?"}
  },
  "operations": {
    "getUserFullInfo": {
      "input": {"userId": "int64"}, "output": "UserFullInfo", "errors": ["failed"],
      "sender": {"class": "TDGetUserFullInfo", "init": "initWithUserId:", "inputs": ["userId"]}
    }
  }
}
```

Scalar kinds are `int64`, `double`, `bool` and `string`. `X?` is optional: the library may give nil, so a path through it needs a converter. `X[]` is a list. The seam is the abstraction: name, typed input, typed output and error kinds. It keeps one adapter field, `sender`, that only the accessor template reads. A different adapter (OpenAPI, protobuf) writes a different one; the bindings do not change.

### 16.5 Checks at generation (each is a build error)

1. A binding names a delegate method that is not in the contract.
2. A contract method has no binding, no `hook: true`, and no `unbound: true`. Unbound is an explicit declaration that the method is not implemented; it is listed in the build note.
3. A `call` names an operation that is not in the seam, or a required input is missing or not in the operation.
4. A type mismatch between a source and a target with no converter.
5. A path through an optional field with no `via`. This is the nil rule of section 10.4, item 5.
6. A `map` or `assign` target is not a content or state field, or a content field is written by no step, no `map` and no hook. It would stay at a zero value, which is the silent default the mapper rules forbid (section 10.4, item 2).
7. A `via` converter is not declared, its header does not declare it, or its input or output count differs from the binding.
8. An `each` path is not a list, or a `toggle` list is not a list of items with that key.
9. A step id repeats, or a reference names a step that runs later.
10. A `session.<name>` is used with no `session` entry.
11. The `sender` class of a seam operation is not declared by the generated TDLib headers (or the adapter's equivalent). Not built: in the prototype a wrong sender class fails when the generated base compiles, not at generation.

### 16.6 The deep delegate: the generated base

For each screen with a binding, uibind emits `<Prefix><Name>BridgeBase.{h,m}`. It is an abstract class that adopts the generated `<Prefix><Name>Bridge` protocol, so every delegate method exists on it. A hand bridge is a subclass. For each delegate method the base:

1. runs `before<Keyword>`, where `<Keyword>` is the first keyword of the selector with its first letter capitalised; if it returns NO, the base completes with nil and makes no call;
2. builds each input from arguments, state, the session or a converter;
3. calls the sender through the accessor template, or runs the steps in order;
4. maps each response through converters into content and state;
5. runs `after<Keyword>`, then completes with nil or with an `NSError` in the screen's domain.

The hooks the subclass may implement:

| Hook | Default in the base | Who implements it |
|---|---|---|
| `session<Name>` | none: the base calls it and the subclass must implement it | subclass, a value from the session |
| `before<Keyword>` | returns YES (proceed) | subclass, a guard that skips a call |
| `after<Keyword>` | empty | subclass, follow-up state |
| hook method (`hook: true`) | raises `NSInternalInconsistencyException` with `not implemented: <Class> <selector>` | subclass, a business rule |
| the binding's `cache` name (from `each`), for example `cachedUser` | returns nil, so the call goes out | subclass, a value already stored by the app |
| `call<Step>` (escape hatch) | sends the generated sender | subclass, only when a call cannot be bound (16.11), counted in the measurements |

An unbound method and an unoverridden hook raise in every build. A missing override is a developer error, and the host test of section 16.10 catches it before a device build. The generator prints one build note per screen that lists its hook methods and its unbound methods, so the state appears in build output.

### 16.7 Where the generated calls come from

- Adapter `tdlib` (designed, not built): reads `tdlib/td_api.tl` with `schema.parse`, the call that `tools/tdlib/repository.lua` already makes. It writes `services/tdlib.json`: one type per TDLib object, one operation per function, the sender class and init that the existing generator emits (for example `TDGetUserFullInfo` and `initWithUserId:`), and `failed` as the error kind of a TDError result. The typed answers are the classes that `tools/tdlib` generates.
- Prototype: `services/tdlib.json` is hand-written for the seven operations the three screens use. Its names are the ones the adapter would write. Check 11 (16.5) is not built, so the sender classes are checked when the generated base compiles. The adapter replaces the file, not the bindings.
- Accessor templates come from the app's configuration (16.13): the client expression (`[[TGClient shared]]`) and the send form (`sendFunction:%s typedCompletion:%s`). The generic generator never names the client class.

### 16.8 What stays hand-written

- Hooks: business rules, guards, derived values, the session value, element caches, and after-hooks with side effects.
- Converters: pure C functions over library types, each with a declared name and signature.
- Nothing else. No UIKit, no navigation, no sender class names, and no `TGClient` call outside a `session` or `cache` hook.

### 16.9 Side by side: Business Location

Four artifacts. The spec is unchanged from the repository (`screens/business/business_location.tsx`, its contract on lines 5 to 10). The binding and the converter declarations are new. The generated base is an excerpt of the planned output. The override is the whole hand file after the change.

Binding (`screens/business/business_location.bind.ts`):

```ts
import type { ScreenBinding } from "uibind";

export const binding: ScreenBinding = {
  session: {userId: "int64"},
  converters: {
    TGBusinessLocationContentFromLocation: {header: "src/TDLibClient/TGBusinessDerivation.h", in: ["BusinessLocation"], out: ["string", "bool", "double", "double"]},
    TGBusinessLocationInput: {header: "src/TDLibClient/TGBusinessDerivation.h", in: ["string", "double", "double", "bool"], out: ["BusinessLocation"]},
  },
  methods: {
    loadWithCompletion: {
      steps: [{call: "getUserFullInfo", id: "full", input: {userId: "session.userId"}}],
      map: [{from: "full.businessInfo.location", via: "TGBusinessLocationContentFromLocation",
        to: ["content.addressText", "content.hasPoint", "content.latitude", "content.longitude"]}],
    },
    saveAddress: {
      steps: [{call: "setBusinessLocation", id: "ok", input: {location: {via: "TGBusinessLocationInput", from: ["args.addressText", "args.latitude", "args.longitude", "args.hasPoint"]}}}],
    },
    setAddressText: {assign: {"content.addressText": "args.value"}},
    setPointOff: {assign: {"content.hasPoint": false}},
    clearLocation: {assign: {"content.addressText": "", "content.hasPoint": false, "content.latitude": 0, "content.longitude": 0}},
    pickedLocation: {assign: {"content.hasPoint": true, "content.latitude": "args.latitude", "content.longitude": "args.longitude"}},
    deleteRowShownWithAddressText: {hook: true},
  },
};
```

Generated base (excerpt, `loadWithCompletion:` only):

```objc
- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	if (![self beforeLoadWithCompletion]) {
		completion(nil);
		return;
	}
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] sendFunction:[[TDGetUserFullInfo alloc] initWithUserId:[self sessionUserId]]
		typedCompletion:^(TDUserFullInfo *full, TDError *error) {
			TGBusinessLocationBridgeBase *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error != nil) {
				completion([NSError errorWithDomain:@"TGBusinessLocationBridge" code:0 userInfo:nil]);
				return;
			}
			NSString *addressText = nil;
			BOOL hasPoint = NO;
			double latitude = 0, longitude = 0;
			TGBusinessLocationContentFromLocation(full.businessInfo.location, &addressText, &hasPoint, &latitude, &longitude);
			strongSelf->_content.addressText = addressText;
			strongSelf->_content.hasPoint = hasPoint;
			strongSelf->_content.latitude = latitude;
			strongSelf->_content.longitude = longitude;
			[strongSelf afterLoadWithCompletion];
			completion(nil);
		}];
}
```

Hand override (`src/Screens/Business/TGBusinessLocationScreenBridge.{h,m}`, the whole file after the change):

```objc
@interface TGBusinessLocationScreenBridge : TGBusinessLocationBridgeBase

@end

@implementation TGBusinessLocationScreenBridge

- (int64_t)sessionUserId {
	return [[TGClient shared].me[@"id"] longLongValue];
}

- (BOOL)deleteRowShownWithAddressText:(NSString *)addressText hasPoint:(BOOL)hasPoint {
	return hasPoint || addressText.length > 0;
}

@end
```

The before file is 6 header lines and 80 implementation lines (16.12 has the measured counts). The hand code left is the session value and the delete-row rule. The converter is `TGBusinessLocationContentFromLocation` in `src/TDLibClient/TGBusinessDerivation.m`, next to the existing input converter.

### 16.10 Testing: a delegate against a generated fake (designed, not built)

The seam describes every operation, so uibind can also emit `<Prefix>Fake<Service>`: one stub per operation that returns a typed fixture set by the test. The test accessor template points `client` at the fake. A host test then runs `load`, `save` and `select` on the subclass and checks the content and the calls the fake recorded. This is the MockMvc pattern with a mocked repository. The prototype builds no fake and no converter tests. Its test is the self-test of the checker and emitter (`uibind/tests/selftest.lua`, 32 checks), which runs in `check`.

### 16.11 What cannot be bound, from the three screens

| Item | Screen | Why it does not bind | Handled by |
|---|---|---|---|
| Contacts coalescing: one request for concurrent loads, a retry window | Close Friends | a request policy in `TGClient`, not a call shape | prototype drops it: concurrent opens send two `TDGetContacts`. A behaviour change, disclosed. Keeping it needs the `call<Step>` escape hatch |
| Element cache `userRecordsById` | Close Friends | a store that other screens share | `cache` hook returns the stored user |
| Caption from loaded, failed and selected count | Close Friends | a rule over state | hook |
| Delete-row rule | Business Location | a rule over two fields | hook |
| Session user id from `self.me` | Business Location | a value from the session | `session` hook |
| Name fallback: name, then username, then the localised bot string | Similar Bots | a converter over two fields and a string | converter (bindable) |
| Partial failure of the fan-out | Similar Bots, Close Friends | the first error fails the step | bound: the fan-out fails on its first error, with no option |
| Load guard on a zero bot id | Similar Bots | a rule before the call | `before` hook |
| Pagination, observers, error kinds | none of the three | not used by these screens | designed only (16.3) |

### 16.12 Measured counts (built prototype)

Hand bridge lines, `.h` plus `.m`, before and after: Business Location 86 → 19 (6 + 80 → 5 + 14); Similar Bots 85 → 38 (8 + 77 → 7 + 31); Close Friends 118 → 23 (6 + 112 → 5 + 18). Hand code added: converters 88 lines (Business Location 8 in `TGBusinessDerivation`, Similar Bots 30 in `Screens/Chat/TGSimilarBotsRows`, Close Friends 50 in `Screens/Settings/TGCloseFriendsRows`). Binding lines: 24, 22 and 28. TDLib methods and a facade line removed: 40 (`setBusinessAddress:`, `similarBotsFor:`, the facade entry).

Over the three screens: 329 lines before and 242 after, a change of −87, or −29 per screen. Generated per screen, not in the repository: Business Location base 135 lines; Similar Bots base and row 128; Close Friends base and row 212.

One-time cost: `uibind/` 1,097 lines (read 23, check 589, emit 446, generate 39), the seam 42, `uibind.json` 9, and the `uigen/generator/screen.lua` refactor +26 net. That is about 1,174 lines. Break-even against −29 per screen is about 40 screens of this shape. Section 12's stop rule reads the marginal average and the growth of generator lines per screen, and this batch's growth is about 390 lines per screen, so the rule stops the batch here.

### 16.12 Accounting

Marginal per screen = hand lines after (hooks, converters, subclass; `.h` plus `.m`) − bridge lines before (`.h` plus `.m`) + binding lines after − 0, since the UI spec is unchanged. One-time cost = new lines of uibind, the seam file and the accessor configuration. Projection = average marginal × screens − one-time, as in section 12. The stop rule reads the marginal average.

### 16.13 App configuration

Each app provides one `uibind.json` with these keys (built):

- `prefix`: the app's symbol prefix (`TG`). The build checks it against the prefix of the uigen build.
- `seam`: the seam file (`services/tdlib.json`).
- `imports`: the headers the generated base imports (`TDLib.h`, `TGClient.h`, `TGClient+TypedAnswer.h`).
- `client`, `send`, `completion`, `error`: the accessor expressions (`[TGClient shared]`, `sendFunction`, `typedCompletion`, `TDError`).

Not built: `adapters`, `fakes` and `targets`. They arrive with the adapter (16.7) and the fake (16.10).

An app with no external library sets `adapters` to `[]` and writes its seam by hand, or has no seam. A screen without a binding keeps its hand bridge, which implements the generated protocol as it does today; uibind runs only over bindings that exist, so no screen fails generation for lacking one.

### 16.14 Differences from the built prototype

- The fan-out has no `onError` option. The first error fails the step.
- A `cache` name is the hook's name (`cachedUser`), not `cache<Op>`. Several steps may name one hook.
- A converter's `header` is a path from the repository root. The generated base imports the header by its file name.
- Converter types are seam type names (`BusinessLocation`, `User[]`), and `row` is the generated row class of the screen's item.
- A toggle may flip `selected`. uigen reserves it as the checkmark bool of an item, so the spec does not declare it, and uibind accepts it as the boolean field.
- A state field of list type is `copy`; a scalar state field is `assign`.
- The base keeps `loadFinished` and `loadFailed` for load methods. The error `NSError` uses the generated protocol's name (`TG<Name>Bridge`) as its domain, not the hand class's name.
- A fan-out element completion returns when the bridge is gone, as the top-level completions do.
- A bare step id is a reference when it is a converter source or the source of an `each` map. Literal strings are unchanged.
- Check 8 no longer rejects a repeated `cache` name, and check 11 is not built (16.5).
- `uibind.json` replaces `app.json` for uibind's own configuration (16.13).
- `services/**.json` joins the feature-coverage sources, so a sender named by the seam counts as used.

## 17. Layering for reuse

The generation layer must be extractable as a reusable repository for iOS 6 apps (P6). The layers below are separate directories with one-way dependencies: a layer may use the layers above it in this list, never the ones below.

| Layer | Directory | Input | Output | Knows a library |
|---|---|---|---|---|
| 1 uigen-core | `uigen/` | UI specs, style files | UI, UI DTOs, delegate protocols, runtime kit | no |
| 2 service seam | `services/*.json` (format in 16.4) | data only | read by layers 3 and 5 | no: names and types only |
| 3 uibind | `uibind/` | bindings, seam, converter headers | deep delegate base, checks, build note | no |
| 4 adapters | `adapters/<name>/`, `tdlib` first | the library's description (`td_api.tl`) | seam JSON, sender templates | yes, only here |
| 5 fake | `fake/` | seam, screen roles | fake services and fixtures | no |
| 6 app | `screens/`, bindings, converters, hooks, `uibind.json` | all of the above | the app | yes |

Repository layout:

```
uigen/                  layer 1: spec/, generator/, schema/, runtime/ (UG*), tests/, lint/
uibind/                 layer 3: bind/ (reader, checker), emit/ (deep delegate base), tests/
services/               layer 2: seam files, one per library (written by an adapter or by hand)
adapters/tdlib/         layer 4: td_api.tl to seam JSON, sender templates
fake/                   layer 5: fake emitter, fixtures
app/                    layer 6: screens/, bindings, converters, hooks, uibind.json, vendor/manifest
```

Lint rules, run by the repository's own build:

- `no-app-identifiers` (in `uigen/`, `uibind/`, `fake/`): fails on `TG`, `TD`, `Telegram` or `tdjson` as whole words, and on any identifier from the app's configuration.
- `no-library-identifiers` (in `uigen/`, `uibind/`, `fake/`): fails on any sender class, any name taken from `td_api.tl`, and any header that the adapter writes. The only layer that may name them is layer 4, and layer 6 names them through `uibind.json`.

Vendoring: an app vendors layers 1 to 5 through `vendor/uigen.manifest.json`. The manifest lists every file with its SHA-256 and the upstream commit. The build recomputes the hashes; a changed, missing or extra file in a vendored directory fails the build. The P6 stop rule is unchanged: stop if the app build needs a file that is not in the manifest.

Chain without a library. An app with no external library still gets layers 1, 3 and 6 when it writes its own seam. With no seam, uigen-core alone still generates the screen, its DTOs and the delegate protocol, and the bridge stays hand-written. No layer above 1 is required for the screen to build.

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

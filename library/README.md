# uigen

uigen generates native table screens from UI specs. A spec is a TSX file that
names a screen's content, its loads, its saves and its rows; the generator
checks it against a catalog of components and writes the screen's Objective-C
(or Swift) classes. The app writes the bridge that connects the screen to its
data and the strings; uigen writes everything else.

This directory is the library. It holds no app code: the runtime is named with
the neutral prefix `UG`, and the app's prefix comes from its config file at
generation time.

## Layout

| Path | What it holds |
|---|---|
| `uigen/generator/generate.lua` | The entry point: `settings_for`, `generate` and the command line (`main`). |
| `uigen/generator/screen.lua` | The Objective-C screen emitter. |
| `uigen/generator/screen_swift.lua` | The Swift screen emitter (the forms the toy uses; see below). |
| `uigen/generator/template_render.lua` | Chooses the template set and the override directory. |
| `uigen/generator/copy.lua` | Copies the runtime into the output with the app's prefix. |
| `uigen/spec/` | The spec reader and checker, the style language, the plugin registry, `dts.lua` (the TypeScript declarations the specs are checked against) and `png.lua`. |
| `uigen/template/engine.lua` | The template engine: a Mustache subset with partials, standalone-line stripping and errors that name the template and line. |
| `uigen/templates/<target>/screen/` | The template set of each target (`objc`, `swift`). |
| `uigen/runtime/` | The `UG`-prefixed Objective-C table runtime, copied with the app's prefix at build. |
| `uigen/schema/` | `options.json` (the config options) and `catalog.json` (the components). |
| `uigen/host/UIKit/` | A UIKit shim for host tests (see below). |
| `uigen/lint/neutral_names.lua` | The mechanism of an app's library-neutral lint. The app supplies the rules. |
| `uigen/examples/toy/` | A second app, with two screens, hand-written delegates and the host test. |
| `uigen/docs/design.md` | The design: what the library generates, what an app supplies, and the decisions. |
| `uigen/docs/parity.md` | What the grammar expresses, feature by feature. |
| `tests/run.lua` | Runs every test of the library; needs no app. |
| `tools/vendor.lua` | Writes and checks the vendor manifest (see "Vendoring"). |

## Generate

From the app's root, with the config file `uigen.json` at that root:

```
"$REVENANT_PATH/xmakew" l -P . <library>/uigen/generator/generate.lua --root <app root>
```

A flag overrides the config file: `--generator swift`, `--out <dir>`,
`--template-dir <dir>`. `--config <file>` names another config file.
`--config-help` prints the table below.

The app calls the entry point from its own build instead, with the same two
steps: `generate.settings_for(root, config, overrides)` resolves the settings,
and `generate.generate(settings)` writes the files.

### The app manifest

An app can name all its screens in one root file, `uigen.app.json`, and pass
that file to the generator instead:

```
"$REVENANT_PATH/xmakew" l -P . <library>/uigen/generator/generate.lua uigen.app.json [--check | --graph]
```

The manifest holds `uigen` (the format version, `1`), `app`, `config` (the
options file, optional), `generator` (optional), `options` (optional, option
names as in the config file), `styles` (style files), `legacy` (Objective-C
classes of hand-written screens that a screen navigates to) and `screens`, a
map from id to `{"$ref": "<spec file>"}`. The id is the spec file's stem.

The checks run together and all their problems are reported at once: every
listed file exists, parses and passes the checker; every spec file under
`screens/*/` is listed (an unlisted one is an orphan); every target a screen
declares resolves to a screen the manifest generates or to a declared
`legacy` class; every `legacy` class is used. The navigation graph is not
stored in the manifest. It is read from the `navigate` entries of the specs:
`--graph` prints it, `--check` validates without writing files. An app builds
through `generate.generate_manifest(file)`.

## Config options

The config file is JSON. Its keys are the option names below. The table comes
from `--config-help`; `tests/run.lua` fails if an option is missing here.

| Option | Flag | Type and default | Meaning |
|---|---|---|---|
| `generator` | `--generator` | string, one of `objc` or `swift`; default `"objc"` | The target. It selects the template set `templates/<generator>/screen` and the statement builders of that target. `swift` covers the forms the toy uses and refuses the rest by name. |
| `prefix` | `--prefix` | string; default `"UG"` | The class prefix written in place of `UG` in every generated name and line. |
| `screens` | `--screens` | string; default `"screens"` | The directory of UI specs, relative to the root, read as `<screens>/<group>/<screen>.tsx`. |
| `output` | `--out` | string; default `"generated"` | The directory for the generated files. A relative path is taken from the root. |
| `templateDir` | `--template-dir` | string; default `""` | The directory of template overrides, relative to the root. A file named like a template replaces that template; the rest come from the template set. |
| `fidelityModule` | `--fidelity-module` | string; default `""` | A module, relative to the root, whose `tokens()` returns the fidelity presets that the specs name. |
| `typeMappings` | config file only | object; default `{}` | Maps a spec type (`text`, `bool`, `int`, `int64`, `double`, `object`) to the type it is declared as in the target: an Objective-C type for `objc`, a Swift type for `swift`. |
| `nameMappings` | config file only | object; default `{}` | Maps a spec file stem to the screen name used in the generated class names, in place of the CamelCase of the stem. |

The command line also takes `--root <dir>`, `--config <file>` and `--config-help`.
An unknown option name, or a value of the wrong type, fails with the name of the
file or flag that gave it.

## Template overrides

A target's template set is the files in `uigen/templates/<target>/screen/`:
`content.h.tmpl`, `content.m.tmpl`, `bridge.h.tmpl`, `controller.h.tmpl`,
`controller.m.tmpl`, and the method fragments `method_*.tmpl`. To change one of
them for an app:

1. Copy the file, keeping its name, into the directory named by `templateDir`
   (for example `templates/content.m.tmpl` at the app root).
2. Edit the copy. Keep the placeholders the generator fills (`{{name}}`,
   `{{#members}}` and so on); the engine's error names the template and the line
   when a placeholder is missing.
3. Run the generator. Only the overridden file changes; the other files come
   from the set.

An override belongs to one target. The toy overrides `content.m.tmpl`, and its
golden test shows that the Swift output does not change. Partials (`{{> name}}`)
resolve through the same override directory first.

## Targets

`objc` generates every form the specs can state. `swift` generates the forms
the toy uses: the switch, destructive, checkmark, text and flat-list rows, the
save guard, the load with a failure toast, and the pop after a save. Any other
form is refused with its name, for example "... not in the Swift target yet".
The Swift output is checked with `swiftc -parse`; it has not been compiled
against a Swift toolchain for iOS, because the iOS 6 SDK cannot build Swift.

## The UIKit shim

`uigen/host/UIKit/` declares the UIKit identifiers that the runtime and the
generated code use, and implements the behaviour the toy's screens reach: the
view tree, target and action on controls, the table's data path, view controller
load and navigation. Selectors declared but not reached raise "unrecognized
selector" if called. It exists so that the real `UGTableScreenController.m`
compiles and runs on the host. It is not UIKit: it models only what the toy's
screens reach.

## Scaffolding

```
"$REVENANT_PATH/xmakew" l -P . <library>/uigen/scaffold/scaffold.lua new-app <dir> [--app NAME] [--prefix P]
"$REVENANT_PATH/xmakew" l -P . <library>/uigen/scaffold/scaffold.lua new-screen <manifest> <id>
```

`new-app` fills an empty directory with a working app: `uigen.app.json`,
`uigen.json` (its `fidelityModule` is `tokens/fidelity.lua`), one sample screen
`screens/sample/sample.tsx`, `styles/app.ts`, `tokens/fidelity.lua`, the sample's
title string `app/objc/<P>Strings.{h,m}` and a hand-written bridge stub
`app/objc/<P>SampleDelegate.{h,m}`. The app name defaults to the directory's name;
the prefix defaults to `UG`. Before it returns it checks the manifest and both
config files against the schemas and the checker; if that fails it removes what
it wrote.

`new-screen` adds `screens/<id>/<id>.tsx` from the template and lists it in the
manifest, which it rewrites with its keys sorted. It refuses an id that is not
lower_snake_case, an id already listed, and a file that exists; it restores the
manifest if the result does not check. It writes no bridge and no string: the
command names the methods and the `<Id>.Title` key the screen needs, and the app
implements them.

The templates are in `uigen/templates/scaffold/`, the same kind of resource as
the objc and Swift template sets. The scaffold test scaffolds into a temporary
directory, checks the result, generates it, compiles the stub and the strings
with `xcrun clang -Werror`, adds a screen and generates again. It does not compile
the generated controller, which needs the UIKit shim (the toy's host test does).

## Editor support

`uigen/editor/` holds three files, emitted from the grammar in `uigen/schema/`:

- `uigen.d.ts`: the `uigen` module for the TSX screens. It declares the props of
  every element (from `catalog.json`), the `ScreenContract` and the event object
  (from `contract.json`), the components as values, and the spec bindings `dto`,
  `item`, `delegate`, `actions`, `styles` and `tokens` as globals. The bindings
  are typed loosely: a screen's `dto` is not yet typed from its own `content`.
- `uigen.schema.json`: JSON Schema for `uigen.json`, from `options.json`.
- `uigen.manifest.schema.json`: JSON Schema for `uigen.app.json`, from
  `manifest.json`.

```
"$REVENANT_PATH/xmakew" l -P . <library>/uigen/editor/emit.lua                    # write the three files here
"$REVENANT_PATH/xmakew" l -P . <library>/uigen/editor/emit.lua --out <dir>        # write them elsewhere
"$REVENANT_PATH/xmakew" l -P . <library>/uigen/editor/emit.lua --check            # fail if a file is out of date
"$REVENANT_PATH/xmakew" l -P . <library>/uigen/editor/emit.lua --validate uigen.app.json
```

`--check` is the golden test: the library's self-test makes the same comparison, so
a change to a grammar file that is not re-emitted fails. `--validate` checks an app's
`uigen.app.json` or `uigen.json` against its schema; the app's gate runs it on
both. The schemas use only the keywords the validator reads (`type`, `const`,
`enum`, `pattern`, `minLength`, `minProperties`, `required`, `properties`,
`additionalProperties`, `items`, `propertyNames`); their patterns are the same in
regular expressions and in Lua patterns.

To use them in an editor, copy or vendor the directory and point the editor at it.
In VS Code, in the app's `.vscode/settings.json`:

```
"json.schemas": [
  {"fileMatch": ["uigen.app.json"], "url": "./vendor/uigen/editor/uigen.manifest.schema.json"},
  {"fileMatch": ["uigen.json"], "url": "./vendor/uigen/editor/uigen.schema.json"}
]
```

For TSX, include `uigen.d.ts` in the TypeScript project and set `"jsx": "react-jsx"` and
`"jsxImportSource": "uigen"`. The app's nine screens and the toy's two screens
pass `tsc --strict` against it (TypeScript 5.9.3, checked by hand, not in the gate);
a deliberately wrong screen fails with the expected errors.

## Tests

From the library's root:

```
"$REVENANT_PATH/xmakew" l -P . tests/run.lua
```

It runs the module self-tests, the neutral lint's mechanism self-test, the
vendor tool's self-test, the check that this README names every option, and the
toy's golden test (both targets, byte for byte), its Swift parse check and its
objc host test. The host test, the Swift check and the scaffold test's compile of
the delegate stub need the Xcode command line tools (`xcrun clang`, `xcrun
swiftc`). Nothing in the run reads an app.

## Vendoring

An app vendors the `uigen/` tree, without `uigen/tests/` and
`uigen/examples/`, into `vendor/uigen/`. It records what it vendored in
`vendor/uigen.manifest.json`:

```
"$REVENANT_PATH/xmakew" l -P . tools/vendor.lua manifest <library root> vendor/uigen.manifest.json \
    version=0.1.0 commit=<library commit> config=uigen.json templateDir=templates
"$REVENANT_PATH/xmakew" l -P . tools/vendor.lua check vendor/uigen vendor/uigen.manifest.json
```

The manifest has `format` (1), `library` (name, version, commit), `vendorDir`,
`app` (the app's config file and its template override directory) and `files`
(the SHA-256 of every vendored file, keyed by its path under `vendor/uigen/`).
`check` exits 1 and names each missing, changed or extra file. The app's gate
runs `check`; an upgrade copies a new tree, writes a new manifest and runs the
gates.

## Status and license

The library is in use by one app and by the toy. The design is
`uigen/docs/design.md`. License: to be decided by the owner; there is no LICENSE
file yet.

## Using it from an app

An app uses the library through one entry point. Every caller of the generator,
the copy and the manifest check imports them through that entry, so moving the
library changes one path:

- `generate` (`uigen/generator/generate.lua`): `settings_for`, `generate`,
  `generate_manifest` and the command line.
- `copy` (`uigen/generator/copy.lua`): the runtime copy with the prefix rewrite.
- `manifest` (`uigen/generator/manifest.lua`): the manifest check, for tools that
  read the screens without writing them.

The app's build calls `generate_manifest` (with `uigen.app.json`) or `generate`
(with `uigen.json`); the app's tools call `manifest` to check a single screen.
A localized key becomes a call to `<prefix>Str_<key>()`, a function the app
provides. The repository reaches the library through `tools/uigen.lua`, the one
module that imports these names; moving the library changes that module only.

Nothing in `library/` reads a file outside it. The library-neutral check of the
repository fails for an app name or a path outside the library in any text file
under `library/`.

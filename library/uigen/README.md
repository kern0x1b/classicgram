# uigen

A generator that turns screen specs (`screens/<group>/<name>.tsx`) into Objective-C
controllers, content and bridge protocols. It knows nothing about the app that uses
it: the app supplies its specs, a prefix, styles, a bridge protocol, strings and any
custom cells through the config and the manifest.

Design and inputs: `docs/design.md`. Parity with the app's hand-written screens:
`docs/parity.md`.

## Entry point

The repository uses uigen through one module, `tools/uigen.lua`. It returns:

- `generate`, `copy`, `manifest`: the generator, runtime copy and manifest check
  (`generator/generate.lua`, `generator/copy.lua`, `generator/manifest.lua`).
- `screen`, `reader`, `checker`: the emitter and the spec reader and checker, for
  tools that look at one screen.
- `neutral`: the names lint (`lint/neutral_names.lua`), used by the library-neutral
  check.
- `runtime_dir`: the runtime sources (`runtime/`).

Callers import `tools/uigen.lua`, never a `library.uigen.*` path directly. Moving the
library changes that module.

## Rules for this folder

- Nothing under `library/` names the app, its prefix or its paths. The library-neutral
  check (`tools/lint/library_neutral.lua`) fails on an app name, on a path that leaves
  the library (parent folders, the app's source or build folders, a home folder) in any
  text file under `library/`.
- Examples, tests and goldens use neutral screens, not the app's.

## Building the library on its own

`library/uigen/xmake.lua` is the library's own project. It needs only this folder and a revenant checkout (`REVENANT_PATH`), like the app's project. It builds the example app `uigen-toy` for iOS 6, armv7:

    "$REVENANT_PATH/xmakew" f -P library/uigen -p iphoneos -a armv7 -y
    "$REVENANT_PATH/xmakew" build -P library/uigen -y uigen-toy

The toy's screens are generated into `library/uigen/build/toy/screens` and its runtime is copied with the toy prefix into `library/uigen/build/toy/runtime`. Moving the library to another repository means moving this folder and changing the revenant path.

## Gallery goldens

`examples/gallery` has neutral screens: a list, a form, settings, a text field, switches, a map, a flat list of components and a single component. Its golden files are written by the generator, not by hand. From the repository root:

    "$REVENANT_PATH/xmakew" l -P . library/uigen/generator/generate.lua --root library/uigen/examples/gallery --config library/uigen/examples/gallery/uigen.json

The output lands in `library/uigen/examples/gallery/generated/uigen_screens`. Copy the `GX*` files it holds into `library/uigen/examples/gallery/expected/objc` and review them before committing.

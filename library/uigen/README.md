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

# Checks

`"$REVENANT_PATH/xmakew" check -P .` runs every check declared in `xmake.lua`. Each check is either a script in this folder
or a module in `tools/lint/`, run through `"$REVENANT_PATH/xmakew" l -P . tools/lint/lint.lua`.

The xmake checks (`strings-self-test`, `nofallback`, `nofallback-self-test`) run the
xmake that is running the check, not whatever `xmake` is first on `PATH`. The header check reads `build/compile-commands.json`,
which the `compile-commands` check writes first.

The TDLib checks read the vendored schema at `tdlib/td_api.tl` and need no installed xmake package.

## Environment gaps

A check that needs something outside the repository says so in its output rather than passing silently.

- `check-bubble-geometry` reads PNG screenshots with its own decoder (`png.lua`, in this folder). It accepts
  8-bit RGB and RGBA non-interlaced PNGs and fails on any other PNG; it never skips and needs no package.

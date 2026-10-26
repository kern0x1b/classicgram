# Checks

`xmake check -P .` runs every check declared in `xmake.lua`. Each check is either a script in this folder
or a module in `scripts/tglint/`, run through `scripts/lint.py`.

The xmake checks (`strings-self-test`, `nofallback`, `nofallback-self-test`) and `header-standalone` run the
xmake that is running the check, not whatever `xmake` is first on `PATH`. The header check takes that binary
as its `--xmake` argument.

The TDLib checks read the vendored schema at `tdlib/td_api.tl` and need no installed xmake package.

## Environment gaps

These checks cannot run on every machine. Each one says so in its output rather than passing silently.

- `check-bubble-geometry` needs the Pillow package (`PIL`) for the Python that runs it. Without Pillow it prints
  `check-bubble-geometry: skipped, the Pillow package (PIL) is not installed ...` and exits 0, so no bubble
  is measured. Install Pillow to run it; this repository does not install it.

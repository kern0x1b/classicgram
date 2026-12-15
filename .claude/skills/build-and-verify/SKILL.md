---
name: build-and-verify
description: Use when building this project with xmake and the revenant toolchain addon, setting up a new git worktree, reading a build failure, checking for duplicate methods after a refactor, or running the layer lint.
---

# Build and verify

Build with Homebrew's xmake 3.1.3. `xmake.lua` takes the toolchain as the addon `toolchain` (pinned in
`xmake-addons.lock`) and the revenant packages from their repository (pinned in `xmake-requires.lock`), so no
checkout path is set. Run every call with `-P .` from the project root.

```
xmake f -P . -p iphoneos -a armv7 -y     # once per checkout and worktree
xmake build -P . -y                      # build/iphoneos/armv7/release/Telegram.app
xmake build -P . -y Telegram-harness     # with the telegramdev:// harness: build/harness/Telegram.app
xmake deb -P . -y                        # the .deb files
xmake check -P .                         # every check declared in xmake.lua
```

- Add `-y` and stdin from `/dev/null` to unattended calls, or xmake waits for an answer.
- The recipes come from the pinned commits: the addon in `xmake-addons.lock`, the revenant repository in
  `xmake-requires.lock`. A configure with a new pin is a change of its own; commit the locks it writes.
- The first configure downloads the packages that are missing from `~/.xmake` and builds some from source.
- After a script change inside a `package()`, raise its `revision`, or the old build is reused.
- Exit 0 means the binary checks passed (minimum iOS version, dyld cache imports, Thumb bits, `__PAGEZERO`, entitlements).
  A refusal names the file; the input is wrong.
- Confirm the bundle is newer than your last edit: `ls -la build/iphoneos/armv7/release/Telegram.app/Telegram`. If a fix
  seems to have no effect, `touch` the file and check that its compile line appears.
- Grep the whole log: `grep -iE "error:|refus|Undefined symbols"`.

## Worktrees

Work only in `.claude/worktrees/<branch>` (git-ignored): `git -C <repo> worktree add .claude/worktrees/<branch> -b <branch> <base>`.

- A fresh worktree lacks `src/Resources/Config/tg_config.h`. Run `xmake l -P . scripts/worktree-prepare.lua`
  inside it, or the build stops at the first include.
- Every call there takes `-P .`; the worktree has its own `xmake.lua`.
- Work is finished when it is merged into the working branch and built there, and its worktree is gone
  (`git worktree remove --force`, then `git worktree prune`). Save any uncommitted diff as a patch outside the repository first.
- Nothing tracked may depend on the owner's notes folder, which is outside the repository and absent from a fresh worktree.

## Duplicate methods

A plain `grep '^- (' | uniq -d` compares only the first line of each selector and misses multi-line ones. Use the check,
which joins each signature to its `{` or `;` first:

```
xmake check -P . duplicate-selectors
```

Run it after any refactor that moves methods between files. Baseline: `scripts/baselines/duplicate-selectors.txt`.

## Lint

- `xmake l -P . tools/lint/lint.lua CHECK [ARGS...]` runs one check. `--list` names them, and
  `--self-test` runs their self-tests.
- A new check is a module in `tools/lint/` plus one `check(...)` line in `xmake.lua`. It reuses `tools/lint/tree.lua`.
- Layer linter, three rules (`rank`, `screen-wall`, `tdlib-schema`), each with a baseline:

  ```
  xmake l -P . tools/lint/lint.lua layer-imports \
    --baseline-rank scripts/baselines/layer-rank.txt \
    --baseline-screen-wall scripts/baselines/layer-screen-wall.txt \
    --baseline-tdlib-schema scripts/baselines/tdlib-schema.txt
  ```

  `--rule NAME` (repeatable) runs a subset. A `[NEW]` line is a new violation: fix it. Never add to a baseline to hide one.

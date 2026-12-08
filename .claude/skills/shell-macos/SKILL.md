---
name: shell-macos
description: Use when writing a shell one-liner, a sed command, an SSH invocation or anything with a glob on this Mac (zsh, BSD tools).
---

# Shell and macOS traps

The Mac's shell is zsh and its tools are BSD, not GNU.

- BSD `sed` ignores GNU `0,/re/` addressing and silently applies the change to every match. For one place, use the
  `Edit` tool. For a scripted edit, write a small Lua script and run it with `"$REVENANT_PATH/xmakew" l -P .`.
- zsh does not word-split an unquoted variable. `SSH="ssh ..."; $SSH "cmd"` fails. Write the full command inline.
- zsh errors on a glob with no match (`rm -f build/*.o` gives `no matches found`). Put `setopt NULL_GLOB` at the top of
  the script, or check that the files exist first.

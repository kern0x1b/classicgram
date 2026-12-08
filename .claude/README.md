# .claude/

What lives here and when each file loads.

## Layout

| Path | Tracked | Loaded when |
|---|---|---|
| `AGENTS.md` (repo root) | Yes | Every session, in full. |
| `.claude/skills/<name>/SKILL.md` | Yes | `description` every session; the body when the task matches it or the skill is invoked by name. |
| `.claude/agents/lead.md` | Yes | When started with `claude --agent lead`. |
| `.claude/settings.json` | Yes | At session start. Wires the `PreToolUse` hook and the permission denies. |
| `.claude/hooks/guard-device.lua` | Yes | Before every `Bash` tool call. Refuses a respring, `uicache`, deleting the app bundle, a hard kill of Telegram, and `telegramdev://send` or `telegramdev://call`. |
| `.claude/README.md` | Yes | Never automatically. Read by a person or by an agent working on `.claude`. |
| `.claude/screenshots/`, `.claude/commands/`, `.claude/AUDIT-LOG.md`, `.claude/clean.sh`, `.claude/settings.local.json`, `.claude/scheduled_tasks.lock`, `.claude/worktree/`, `.claude/worktrees/` | No, gitignored | Machine-local. Never automatically. |

Do not widen the gitignore to all of `.claude/`. For new machine-local material, add only its specific path.

## Where a new rule goes

- Applies to every task: `AGENTS.md`. Keep it under 200 lines.
- Applies to one kind of task: a skill.
- Must hold with no exception: a `PreToolUse` or `PostToolUse` hook in `.claude/settings.json`. Prose is a request, not a guarantee.

## Adding a skill

1. Create `.claude/skills/<name>/SKILL.md` with frontmatter:
   ```yaml
   ---
   name: <name>
   description: Use when <the specific trigger>. Covers <the one-line scope>.
   ---
   ```
   `name`: lowercase letters, digits and hyphens, at most 64 characters. `description`: at most 1024 characters, starting
   with the trigger. A vague description either never fires or fires on everything.
2. Write the body as procedure and fact: commands, file paths, the checks to run. Keep it under 500 lines; move detail
   into sibling files one level deep. A rule that has a reason states it in one phrase.
3. Verify every command, path and name against the repository before writing it down.
4. Do not add a skill that no task matches.

## Current skills

- **`device-deploy`**: the two devices: building for them, SSH, swapping app files, the debug harness, crash logs.
- **`look-verify`**: judging a screenshot: `scripts/check-bubble-geometry.lua`, nearest-neighbour zoom, the look authority order.
- **`build-and-verify`**: the armv7 build, worktrees, the duplicate-selector check, the lint checks.
- **`objc-ios6`**: the iOS 6 SDK ceiling, the in-house replacements, the TDLib id types.
- **`shell-macos`**: zsh and BSD traps.

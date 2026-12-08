---
name: look-verify
description: Use before claiming a screenshot proves a UI change works, or when judging a chat bubble, timestamp plate or avatar layout by eye.
---

# Look verify

A visual impression is not a check. Run the mechanical checker on every screenshot-based claim:

```
"$REVENANT_PATH/xmakew" l -P . scripts/check-bubble-geometry.lua /path/to/screenshot.png
```

It finds the chat bubbles and checks each one's tail, bottom curve, avatar alignment and timestamp plate (which must be
outside the bubble). Exit 0: all pass. Exit 1: a bubble failed, or none was found. Read which line failed before calling
it noise.

Known false results: "no bubbles found" on a non-chat screen is not a defect; a `[SKIP]` avatar in an avatarless chat is
correct; a single tiny near-white region can be an artifact, so check it by eye.

The checker does not judge colour, text or content. Check by eye: the fill (white incoming, pale green outgoing), text
clipping at the corners, and that the plate does not overlap the bubble edge.

- Zoom only with nearest-neighbour. A smoothed resize erases tails and plate edges.
- Look comes from the 2013 Telegram for iOS design screenshots (kept outside the repository). Behaviour comes from the
  modern Telegram-iOS client. This repository's own code comes last. Do not copy a modern screenshot as the look, and
  do not copy 2013 layout for a behaviour that TDLib now handles differently.

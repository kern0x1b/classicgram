# Evidence tools

`armdis.lua` and `xref.lua` read a Mach-O image and print Thumb code with
annotations. They replace the Python `armdis.py` and `xref.py`, which used the
capstone disassembler. Capstone is no longer available, so the Lua runs
`llvm-objdump` from the revenant LLVM package instead. The Python tools cannot
be run in this repository any more. The Lua output has not been compared with
the Python output. It was only checked against expected values worked out from
the Python source.

## Usage

    "$REVENANT_PATH/xmakew" l -P . tweaks/system-call/evidence/tools/armdis.lua IMAGE NEEDLE|- ADDR_HEX [COUNT]
    "$REVENANT_PATH/xmakew" l -P . tweaks/system-call/evidence/tools/xref.lua IMAGE NEEDLE

`armdis.lua` disassembles `COUNT` times 4 bytes (default 400) from `ADDR_HEX`. It stops after `pop {..., pc}` or `bx lr`, and at a word llvm cannot
decode. `NEEDLE` is only used for a dyld shared cache (`-` for none).

## How the disassembly runs

`llvm-objdump` is found from `build/compile-commands.json`: the first entry's
clang directory plus `llvm-objdump`. The clang package of the current build has
no `llvm-objdump`, so when that is missing the tool takes the first
`llvm-objdump` under the other packages of the same LLVM root. The tool stops
with a message if none exists or if the compile commands file is missing. `build/compile-commands.json` is git-ignored and must be copied
into a fresh worktree.

Instructions are passed to llvm as a synthetic 32-bit Mach-O object (cputype 12,
cpusubtype 9, MH_OBJECT) with one `__TEXT,__text` section placed at the image's
virtual address. The bytes come from the image, so dyld shared caches are read
through the Lua `objcdump` reader first. llvm decodes the symbol-less section as
Thumb with `--triple=thumbv7-apple-ios6.0`. No extra Thumb symbol is needed.
Symbol names in the annotations come from the image's own symbol table, as in
the Python.

## Text differences from capstone

- Mnemonics: llvm writes some wide Thumb-2 forms with a `.w` suffix (`add.w`,
  `mov.w`, `pop.w`, `b.w`) and capstone may have spelled them differently. The
  parser compares mnemonics exactly, as the Python did. A `.w` form that llvm
  prints is not annotated. I could not check which spellings capstone used.
- Conditional forms: `it` blocks and `movweq` style suffixes are printed as
  llvm prints them. `movw`/`movt` and `ldr` are matched by prefix, so
  `movweq` and `ldrb` are handled. `addeq`, `moveq` and `bleq` are not matched,
  as the Python did.
- Immediates: llvm writes them in hex (`#0x1`). Capstone's text printed `#1`
  in places. The parser reads both.
- Memory operands: llvm writes `[pc, #0x20]`, and `[pc]` when the offset is 0.
  A pre-indexed writeback `[rN, #imm]!` is parsed. A post-indexed load
  (`[rN], #imm`) is not annotated, as in the Python, because it has three
  operands.
- Register names: llvm prints `r9` to `r12`, `sp`, `lr` and `pc`. Capstone may
  print aliases such as `ip` and `fp`. The parser maps both.
- Branch targets: llvm writes `bl 0x1358 <_ext_call>`. The `<symbol>` part and
  llvm's `@ imm = ...` or `@ 0x...` comments are removed. The note shows the
  name from the image's symbol table. Only `bl` and `blx` are annotated, as in
  the Python, so `b.w` is never annotated.
- Layout: the output line is still `%08x  %-8s %s` followed by `    ; note`.
  Only the mnemonic and operand text differ from capstone.

## Instruction shapes the parser does not recognise

These are not annotated. The Python did not annotate them either, unless noted:

- `add rd, rn, rm` where the last operand is not `pc`, and `add` with an
  immediate last operand.
- `ldr` with three or more operands (`ldrd`, post-indexed loads).
- `mov rd, #imm`. The Python does not change the tracked value for an immediate
  move. The Lua does the same.
- `bl`/`blx` through a register, and `b`, `b.w`, `bleq` and other branches.
- Any instruction llvm prints as `<unknown>` or as a `.` directive (`.short`,
  `.word`). armdis stops there, as the Python did when capstone could not decode
  a word. xref ignores those lines.

## Differences in xref

`xref.lua` scans the whole `__text` section in one linear pass. llvm and
capstone sweep differently after undecodable bytes, and both decode literal
pools (data words) as instructions. Spurious hits in pool areas can therefore
differ from the Python. The `cstring at [...]` line lists the addresses in
ascending order. The Python printed them in set order.

## Python behaviour kept on purpose

- A load with a register offset (`[rN, rM, lsl #2]`) is read at base plus 0,
  because the Python ignored the index register.
- For an even address, a symbol name appears twice in a note, once from each of
  the two lookups in the Python.
- `[-> sel]` is empty for the usual selector load. The register holds the
  method-name pointer, which `resolve_literal` does not check. The `= ...` note
  on the load line shows the `sel:` name.
- Lookups the Python wrapped in try/except (class names, CFString text, the
  `ldr` reads) are wrapped in `try` here, so their errors are dropped silently.
  Other lookups fail the run, as they did in the Python.

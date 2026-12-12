-- Refuses a hand-written table screen that has no uigen spec.
--
-- A view controller in src/ that owns a UITableView must subclass a generated
-- controller (uigen.app.json owns its table), or be named in the "Hand-made
-- screens" section of docs/MAINTAINING.md with the reason it stays hand-made.
-- Run with `xmakew l -P . tools/screens/table_screen_gate.lua`.

import("table_screen", {rootdir = os.scriptdir()})
import("generate", {rootdir = path.join(os.scriptdir(), "..", "..", "library", "uigen", "generator")})
import("manifest", {rootdir = path.join(os.scriptdir(), "..", "..", "library", "uigen", "generator")})

local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))

local function generated_classes()
    local settings, m = generate.manifest_settings(path.join(ROOT, "uigen.app.json"))
    manifest.check(m, settings)
    local classes = {}
    for _, item in ipairs(m.screens) do
        classes[item.class] = true
    end
    return classes
end

local function source_files()
    local files = {}
    for _, pattern in ipairs({path.join(ROOT, "src", "**.h"), path.join(ROOT, "src", "**.m")}) do
        for _, file in ipairs(os.files(pattern) or {}) do
            table.insert(files, file)
        end
    end
    table.sort(files)
    return files
end

local generated = generated_classes()
local found = {}
for _, file in ipairs(source_files()) do
    table_screen.scan_text(found, path.relative(file, ROOT), io.readfile(file))
end
local tables = table_screen.table_screens(found)

local docs = io.readfile(path.join(ROOT, "docs", "MAINTAINING.md"))
local hand_made = table_screen.hand_made_names(docs)
if not hand_made then
    raise("docs/MAINTAINING.md has no '" .. table_screen.SECTION .. "' section listing the hand-made screens")
end

local specced, listed, violations = table_screen.judge(tables, generated, hand_made)
if #violations > 0 then
    raise("a table screen has no uigen spec and is not listed as hand-made in docs/MAINTAINING.md:\n" .. table.concat(violations, "\n"))
end
print(string.format("table screen check passed: %d table controller(s) on generated classes, %d hand-made", specced, listed))

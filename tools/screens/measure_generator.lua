-- Measures the uigen generator on the app manifest: wall time of the generation
-- (median of RUNS runs, into a scratch directory), the number of generated
-- files and their bytes. It writes nothing into the repository's goldens.
--
--   xmakew l -P . tools/screens/measure_generator.lua [runs]
--
-- The scratch directory is build/scratch/measure, git-ignored with the rest of build/.

import("library.uigen.generator.generate", {rootdir = os.projectdir()})

local RUNS = tonumber(arg and arg[1]) or 3
local ROOT = os.projectdir()
local OUT = path.join(ROOT, "build", "scratch", "measure")

local function measure_once()
    local started = os.mclock()
    local settings = generate.manifest_settings(path.join(ROOT, "uigen.app.json"))
    local loaded = os.mclock()
    settings.output_dir = OUT
    os.tryrm(OUT)
    generate.generate(settings)
    local finished = os.mclock()
    return (finished - started) / 1000, (loaded - started) / 1000, (finished - loaded) / 1000
end

local function files_and_bytes()
    local files, bytes = 0, 0
    for _, file in ipairs(os.files(path.join(OUT, "**"))) do
        files = files + 1
        bytes = bytes + #io.readfile(file)
    end
    return files, bytes
end

local times, loads, writes = {}, {}, {}
for run = 1, RUNS do
    local total, load, write = measure_once()
    table.insert(times, total)
    table.insert(loads, load)
    table.insert(writes, write)
end
table.sort(times)
table.sort(loads)
table.sort(writes)
local middle = math.ceil(RUNS / 2)
local files, bytes = files_and_bytes()
print(string.format("generator: %d runs, median %.3f s (min %.3f s, max %.3f s)",
    RUNS, times[middle], times[1], times[#times]))
print(string.format("  load and check the manifest and specs: median %.3f s", loads[middle]))
print(string.format("  generate and write the screens: median %.3f s", writes[middle]))
print(string.format("generated: %d file(s), %d bytes", files, bytes))

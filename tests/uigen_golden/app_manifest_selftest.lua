local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local generate = import("library.uigen.generator.generate", {rootdir = ROOT})

local checks, failures = 0, 0

local function expect(condition, label, detail)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        io.write("FAIL " .. label .. (detail and (": " .. detail) or "") .. "\n")
    end
end

local work = path.join(os.tmpdir(), "uigen-app-manifest-selftest")
os.tryrm(work)
os.mkdir(work)

local direct = path.join(work, "direct")
local via_manifest = path.join(work, "manifest")

generate.generate(generate.settings_for(ROOT, path.join(ROOT, "uigen.json"), {output = direct}))

local settings, m, edges = generate.manifest_settings(path.join(ROOT, "uigen.app.json"))
expect(#m.screens == 123, "the app manifest lists the one hundred and twenty-three .tsx screens", tostring(#m.screens))
expect(#edges == 2, "the app manifest has the two navigation edges to legacy pickers", tostring(#edges))
settings.output_dir = via_manifest
generate.generate(settings)

local direct_files = os.files(path.join(direct, "*"))
local manifest_files = os.files(path.join(via_manifest, "*"))
table.sort(direct_files)
table.sort(manifest_files)
expect(#direct_files > 0, "the direct route writes app screens")
expect(#direct_files == #manifest_files, "both routes write the same number of files", #direct_files .. " and " .. #manifest_files)
for _, file in ipairs(direct_files) do
    local name = path.filename(file)
    local other = path.join(via_manifest, name)
    expect(os.isfile(other), "the manifest route writes " .. name)
    if os.isfile(other) then
        expect(io.readfile(file, {encoding = "binary"}) == io.readfile(other, {encoding = "binary"}), name .. " is byte-identical between the two routes")
    end
end

os.tryrm(work)

io.write(string.format("app manifest self-test: %d checks, %d failures\n", checks, failures))
if failures > 0 then
    raise("%s", "app manifest self-test failed")
end

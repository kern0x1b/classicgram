local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local generate = import("generator.generate", {rootdir = path.join(ROOT, "uigen")})
local manifest = import("generator.manifest", {rootdir = path.join(ROOT, "uigen")})
local json = import("core.base.json")

local checks, failures = 0, 0

local function expect(condition, label, detail)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        io.write("FAIL " .. label .. (detail and (": " .. detail) or "") .. "\n")
    end
end

local work = path.join(os.tmpdir(), "uigen-manifest-selftest")
os.tryrm(work)
os.mkdir(work)

local venue = io.readfile(path.join(ROOT, "uigen", "tests", "fixtures", "venue.tsx"))
local picker = (venue:gsub("AcmeLocationPickerViewController", "AcPickerController"))
local broken = (venue:gsub('to: "LocationPicker"', 'to: "Nowhere"'))
local presets = {settings_grouped_reload = {separator = "system", alignment = "system", link_highlight = "system", appear = "reload", untitled_header = 8, untitled_footer = 1, row_height = 44}}

local function project(name, files, manifest_table)
    local root = path.join(work, name)
    os.mkdir(root)
    for rel, text in pairs(files) do
        local file = path.join(root, rel)
        os.mkdir(path.directory(file))
        io.writefile(file, text, {encoding = "binary"})
    end
    local file = path.join(root, "uigen.app.json")
    io.writefile(file, json.encode(manifest_table), {encoding = "binary"})
    return file
end

local function base(changes)
    local m = {
        uigen = 1,
        app = "Acme",
        generator = "objc",
        legacy = {"AcmeLocationPickerViewController"},
        screens = {venue = {["$ref"] = "screens/group/venue.tsx"}, picker = {["$ref"] = "screens/group/picker.tsx"}},
        options = {prefix = "Ac", output = "build/out", fidelity = presets},
    }
    for key, value in pairs(changes or {}) do
        m[key] = value
    end
    return m
end

local function screen_files()
    return {["screens/group/venue.tsx"] = venue, ["screens/group/picker.tsx"] = picker}
end

local function checked(file)
    local edges, m, failure = nil, nil, nil
    try {
        function ()
            local _, loaded, found = generate.manifest_settings(file)
            m, edges = loaded, found
        end,
        catch {
            function (errors)
                failure = tostring(errors)
            end
        }
    }
    return edges, m, failure
end

local function refused(label, fragment, file)
    local _, _, failure = checked(file)
    expect(failure ~= nil and failure:find(fragment, 1, true) ~= nil, label, failure or "accepted")
end

local function edge_from(edges, from)
    for _, edge in ipairs(edges) do
        if edge.from == from then
            return edge
        end
    end
    return nil
end

local valid = project("valid", screen_files(), base())
local edges, m, valid_failure = checked(valid)
expect(valid_failure == nil, "a valid manifest passes the checks", valid_failure)
if edges then
    expect(#m.screens == 2, "a valid manifest lists its two screens")
    expect(#edges == 2, "a navigate used twice is one edge", tostring(#edges))
    local venue_edge = edge_from(edges, "venue")
    expect(venue_edge ~= nil and venue_edge.legacy and venue_edge.class == "AcmeLocationPickerViewController", "a target that is a declared legacy class is a legacy edge")
    expect(venue_edge ~= nil and venue_edge.delegate == "pickedLocation" and #venue_edge.params == 3 and venue_edge.selector == "onPicked" and #venue_edge.args == 2, "a legacy edge carries its params and its result")
    local picker_edge = edge_from(edges, "picker")
    expect(picker_edge ~= nil and picker_edge.screen == "picker" and not picker_edge.legacy, "a target whose class a manifest screen generates is a screen edge")
    local graph = manifest.graph_text(edges)
    expect(graph:find("venue -> LocationPicker = AcmeLocationPickerViewController (legacy); params: hasPoint, latitude, longitude; result: pickedLocation <- onPicked(latitude, longitude)", 1, true) ~= nil, "the graph names the legacy edge with params and result", graph)
    expect(graph:find("picker -> LocationPicker = screen picker", 1, true) ~= nil, "the graph names the screen edge", graph)
    local output = path.join(work, "valid", "build", "out")
    generate.generate_manifest(valid)
    expect(os.isfile(path.join(output, "AcVenueController.m")), "generating a manifest writes its venue screen")
    expect(os.isfile(path.join(output, "AcPickerController.m")), "generating a manifest writes its picker screen")
end

refused("a target class that is neither a screen nor declared legacy is refused", "not declared in legacy",
    project("undeclared", screen_files(), base({legacy = {}})))

refused("a legacy class that no target uses is refused", "legacy class AcUnusedViewController is no screen's target",
    project("unused_legacy", screen_files(), base({legacy = {"AcmeLocationPickerViewController", "AcUnusedViewController"}})))

refused("a listed screen file that is missing is refused", "names screens/group/gone.tsx, which does not exist",
    project("missing", screen_files(), base({screens = {venue = {["$ref"] = "screens/group/venue.tsx"}, gone = {["$ref"] = "screens/group/gone.tsx"}}})))

local extra_files = screen_files()
extra_files["screens/group/extra.tsx"] = venue
refused("a screen file the manifest does not list is an orphan", "screens/group/extra.tsx is a screen file the manifest does not list",
    project("orphan", extra_files, base()))

refused("an id that is not the file stem is refused", "the id must be its file stem 'venue'",
    project("stem", screen_files(), base({screens = {other = {["$ref"] = "screens/group/venue.tsx"}, picker = {["$ref"] = "screens/group/picker.tsx"}}})))

refused("an id that is not lower_snake_case is refused", "is not a lower_snake_case id",
    project("id_case", screen_files(), base({screens = {Venue = {["$ref"] = "screens/group/venue.tsx"}, picker = {["$ref"] = "screens/group/picker.tsx"}}})))

refused("an unknown top-level key is refused", "unknown key 'bogus'",
    project("unknown_key", screen_files(), base({bogus = 1})))

refused("a navigate to an undeclared target is refused", "navigate to 'Nowhere' is not a declared target",
    project("undeclared_navigate", {["screens/group/venue.tsx"] = broken, ["screens/group/picker.tsx"] = picker}, base()))

refused("two screens that generate the same class are refused", "both generate AcABController",
    project("same_class", {["screens/group/a_b.tsx"] = venue, ["screens/group/a__b.tsx"] = venue}, base({
        screens = {a_b = {["$ref"] = "screens/group/a_b.tsx"}, a__b = {["$ref"] = "screens/group/a__b.tsx"}},
    })))

refused("a missing style file is refused", "style file tokens/missing.ts does not exist",
    project("missing_style", screen_files(), base({styles = {"tokens/missing.ts"}})))

refused("a generator named twice is refused", "generator is set twice",
    project("generator_twice", screen_files(), base({options = {prefix = "Ac", generator = "objc", output = "build/out", fidelity = presets}})))

os.tryrm(work)

io.write(string.format("uigen manifest self-test: %d check(s), %d failure(s)\n", checks, failures))
if failures > 0 then
    raise("%s", "uigen manifest self-test failed")
end

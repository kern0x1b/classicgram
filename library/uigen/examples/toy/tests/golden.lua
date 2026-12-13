local TOY = path.absolute(path.join(os.scriptdir(), ".."))
local LIB = path.absolute(path.join(TOY, "..", "..", ".."))
local generate = import("uigen.generator.generate", {rootdir = LIB})

local checks, failures = 0, 0

local function check(condition, label)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        io.write("FAIL " .. label .. "\n")
    end
end

-- The build folder of the repository root, shared by every checkout (library/ has none of its own).
local work = path.join(LIB, "..", "build", "uigen-toy-golden")
os.tryrm(work)
os.mkdir(work)

local function generate_into(name, overrides)
    local out = path.join(work, name)
    os.mkdir(out)
    overrides.output = out
    generate.generate(generate.settings_for(TOY, path.join(TOY, "uigen.json"), overrides))
    return out
end

local function compare(actual_dir, expected_dir, label)
    local expected = os.files(path.join(expected_dir, "*"))
    local actual = os.files(path.join(actual_dir, "*"))
    local expected_names = {}
    check(#expected > 0, label .. ": the golden directory holds the reviewed output")
    check(#actual == #expected, label .. ": the generator writes exactly the golden files")
    for _, file in ipairs(expected) do
        local name = path.filename(file)
        expected_names[name] = true
        local generated = path.join(actual_dir, name)
        check(os.isfile(generated), label .. ": the generator writes " .. name)
        if os.isfile(generated) then
            check(io.readfile(generated, {encoding = "binary"}) == io.readfile(file, {encoding = "binary"}), label .. ": " .. name .. " is byte-identical to its golden copy")
        end
    end
    for _, file in ipairs(actual) do
        check(expected_names[path.filename(file)] == true, label .. ": no file beyond the golden set: " .. path.filename(file))
    end
end

local objc = generate_into("objc", {})
compare(objc, path.join(TOY, "expected", "objc"), "objc")

local swift = generate_into("swift", {generator = "swift"})
compare(swift, path.join(TOY, "expected", "swift"), "swift")

check(io.readfile(path.join(objc, "TYNoteEditorContent.m"), {encoding = "binary"}):find("toyTemplateName", 1, true) ~= nil, "the templateDir override replaces content.m in the objc set")
check(#os.files(path.join(swift, "*.m")) == 0 and #os.files(path.join(swift, "*.h")) == 0, "the flipped generator writes no objc file")
check(io.readfile(path.join(swift, "TYNoteEditorContent.swift"), {encoding = "binary"}):find("toyTemplateName", 1, true) == nil, "the override names an objc template, so the swift content is the set's own")

os.tryrm(work)

io.write(string.format("uigen toy golden test: %d check(s), %d failure(s)\n", checks, failures))
if failures > 0 then
    raise("%s", "uigen toy golden test failed")
end

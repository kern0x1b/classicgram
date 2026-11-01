local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local screen = import("library.uigen.generator.screen", {rootdir = ROOT})
local fidelity = import("tokens.fidelity", {rootdir = ROOT}).tokens()

local checks, failures = 0, 0

local function check(condition, label)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        io.write("FAIL " .. label .. "\n")
    end
end

local expected_dir = path.join(os.scriptdir(), "expected")
local out = path.join(os.tmpdir(), "uigen-golden")
os.tryrm(out)
os.mkdir(out)
screen.generate_specs(ROOT, out, "TG", fidelity)

local expected = os.files(path.join(expected_dir, "*"))
local actual = os.files(path.join(out, "*"))
local expected_names = {}
check(#expected > 0, "the golden directory holds the reviewed output")
check(#actual == #expected, "the emitter writes exactly the golden files")
for _, file in ipairs(expected) do
    local name = path.filename(file)
    expected_names[name] = true
    local generated = path.join(out, name)
    check(os.isfile(generated), "the emitter writes " .. name)
    if os.isfile(generated) then
        check(io.readfile(generated, {encoding = "binary"}) == io.readfile(file, {encoding = "binary"}), name .. " is byte-identical to its golden copy")
    end
end
for _, file in ipairs(actual) do
    check(expected_names[path.filename(file)] == true, "no file beyond the golden set: " .. path.filename(file))
end
os.tryrm(out)

io.write(string.format("uigen golden self-test: %d check(s), %d failure(s)\n", checks, failures))
if failures > 0 then
    raise("%s", "uigen golden self-test failed")
end

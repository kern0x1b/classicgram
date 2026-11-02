import("core.base.json")

local LIB = path.absolute(path.join(os.scriptdir(), ".."))
local xmake = os.programfile()
local neutral = import("uigen.lint.neutral_names", {rootdir = LIB})

local ran = 0
local failed = {}

local function run(label, args)
    ran = ran + 1
    io.write("== " .. label .. "\n")
    io.flush()
    local code = os.execv(xmake, args, {try = true})
    if code ~= 0 then
        table.insert(failed, label)
    end
end

local function run_script(script)
    run(path.relative(script, LIB), {"lua", script})
end

local function run_neutral_mechanism()
    ran = ran + 1
    io.write("== neutral lint mechanism self-test\n")
    if neutral.self_test() > 0 then
        table.insert(failed, "neutral lint mechanism self-test")
    end
end

local function run_readme()
    ran = ran + 1
    io.write("== README names every config option\n")
    local readme = path.join(LIB, "README.md")
    local text = os.isfile(readme) and io.readfile(readme) or ""
    local schema = json.decode(io.readfile(path.join(LIB, "uigen", "schema", "options.json")))
    local missing = {}
    for _, option in ipairs(schema.options) do
        if not text:find("`" .. option.name .. "`", 1, true) then
            table.insert(missing, option.name)
        end
    end
    if #missing > 0 then
        table.insert(failed, "README does not name " .. table.concat(missing, ", "))
    end
end

local tests = os.files(path.join(LIB, "uigen", "tests", "*.lua"))
table.sort(tests)
for _, script in ipairs(tests) do
    run_script(script)
end

run_neutral_mechanism()
run("tools/vendor.lua self-test", {"lua", path.join(LIB, "tools", "vendor.lua"), "self-test"})
run_readme()

run_script(path.join(LIB, "uigen", "examples", "toy", "tests", "golden.lua"))
run_script(path.join(LIB, "uigen", "examples", "toy", "tests", "swift.lua"))
run_script(path.join(LIB, "uigen", "examples", "toy", "tests", "host.lua"))

io.write(string.format("library tests: %d run, %d failed\n", ran, #failed))
if #failed > 0 then
    raise("%s", "library tests failed: " .. table.concat(failed, "; "))
end

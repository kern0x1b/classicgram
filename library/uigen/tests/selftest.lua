local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local generator = import("generator.copy", {rootdir = path.join(ROOT, "uigen")})

local checks, failures = 0, 0

local function check(condition, label)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        io.write("FAIL " .. label .. "\n")
    end
end

check(generator.rewrite_text('#import "UGTableScreen.h"\n@interface UGTableScreen : NSObject', "XX")
    == '#import "XXTableScreen.h"\n@interface XXTableScreen : NSObject', "a class and its import are renamed together")
check(generator.rewrite_text("DEBUGGING UGX kUGTable UGtable UIButton", "XX") == "DEBUGGING XXX kUGTable UGtable UIButton",
    "a prefix inside a longer word and a prefix before a lowercase letter are left alone")
check(generator.rewrite_text("UGSegmentedSwitch UGGroupedMetrics", "XX") == "XXSegmentedSwitch XXGroupedMetrics",
    "every kit name at a word start is renamed")
check(generator.rewrite_name("UGTableScreen.h", "XX") == "XXTableScreen.h", "a file name is renamed")
check(generator.rewrite_name("UGtable.h", "XX") == "UGtable.h", "a file name without an uppercase letter after the prefix is kept")

local out = path.join(os.tmpdir(), "uigen-selftest")
os.tryrm(out)
local copied = generator.copy(path.join(ROOT, "uigen", "runtime"), out, "XX")
local expected = #os.files(path.join(ROOT, "uigen", "runtime", "*.h")) + #os.files(path.join(ROOT, "uigen", "runtime", "*.m"))
check(#copied == expected, "every kit header and implementation is copied")
local residue = 0
for _, file in ipairs(copied) do
    if io.readfile(file):find("%f[%w_]UG%u") then
        residue = residue + 1
    end
end
check(residue == 0, "no copied file keeps a kit prefix at a word start")
check(#os.files(path.join(out, "*")) == #copied, "a second copy leaves exactly the copied files")
os.rm(out)

io.write(string.format("uigen self-test: %d check(s), %d failure(s)\n", checks, failures))
if failures > 0 then
    raise("%s", "uigen self-test failed")
end

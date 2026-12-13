local TOY = path.absolute(path.join(os.scriptdir(), ".."))
local LIB = path.absolute(path.join(TOY, "..", "..", ".."))
local generate = import("uigen.generator.generate", {rootdir = LIB})
local copy = import("uigen.generator.copy", {rootdir = LIB})

-- The build folder of the repository root, shared by every checkout (library/ has none of its own).
local out = path.join(LIB, "..", "build", "uigen-toy-host")
os.tryrm(out)
os.mkdir(out)

local settings = generate.settings_for(TOY, path.join(TOY, "uigen.json"), {output = path.join(out, "generated")})
generate.generate(settings)
local prefix = settings.prefix
copy.copy(path.join(LIB, "uigen", "runtime"), path.join(out, "runtime"), prefix)

local sources = {}
local function add(dir, pattern)
    for _, file in ipairs(os.files(path.join(dir, pattern))) do
        table.insert(sources, file)
    end
end
add(path.join(out, "generated"), "*.m")
add(path.join(out, "runtime"), "*.m")
table.insert(sources, path.join(LIB, "uigen", "host", "UIKit", "UIKit.m"))
add(path.join(TOY, "app", "objc"), "*.m")
add(path.join(TOY, "host"), "*.m")

local binary = path.join(out, "toy-host")
local args = {"clang", "-fobjc-arc",
    "-I", path.join(out, "generated"), "-I", path.join(out, "runtime"),
    "-I", path.join(LIB, "uigen", "host"), "-I", path.join(TOY, "app", "objc"), "-I", path.join(TOY, "host"),
    "-framework", "Foundation", "-framework", "CoreGraphics", "-framework", "QuartzCore"}
for _, file in ipairs(sources) do
    table.insert(args, file)
end
table.insert(args, "-o")
table.insert(args, binary)
os.vrunv("xcrun", args)

local stdout = os.iorunv(binary, {})
io.write(stdout)

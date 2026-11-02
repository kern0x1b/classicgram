local TOY = path.absolute(path.join(os.scriptdir(), ".."))
local ROOT = path.absolute(path.join(TOY, "..", "..", "..", ".."))
local generate = import("library.uigen.generator.generate", {rootdir = ROOT})
local copy = import("library.uigen.generator.copy", {rootdir = ROOT})

local out = path.join(ROOT, "build", "uigen-toy-host")
os.tryrm(out)
os.mkdir(out)

local settings = generate.settings_for(TOY, path.join(TOY, "uigen.json"), {output = path.join(out, "generated")})
generate.generate(settings)
local prefix = settings.prefix
copy.copy(path.join(ROOT, "library", "uigen", "runtime"), path.join(out, "runtime"), prefix)

local sources = {}
local function add(dir, pattern)
    for _, file in ipairs(os.files(path.join(dir, pattern))) do
        table.insert(sources, file)
    end
end
add(path.join(out, "generated"), "*.m")
add(path.join(out, "runtime"), "*.m")
table.insert(sources, path.join(ROOT, "library", "uigen", "host", "UIKit", "UIKit.m"))
add(path.join(TOY, "app", "objc"), "*.m")
add(path.join(TOY, "host"), "*.m")

local binary = path.join(out, "toy-host")
local args = {"clang", "-fobjc-arc",
    "-I", path.join(out, "generated"), "-I", path.join(out, "runtime"),
    "-I", path.join(ROOT, "library", "uigen", "host"), "-I", path.join(TOY, "app", "objc"), "-I", path.join(TOY, "host"),
    "-framework", "Foundation", "-framework", "CoreGraphics", "-framework", "QuartzCore"}
for _, file in ipairs(sources) do
    table.insert(args, file)
end
table.insert(args, "-o")
table.insert(args, binary)
os.vrunv("xcrun", args)

local stdout = os.iorunv(binary, {})
io.write(stdout)

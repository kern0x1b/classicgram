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
copy.copy(path.join(TOY, "host", "stand_in"), path.join(out, "stand_in"), prefix)

local runtime_model = {"UGTableScreen", "UGTableRow", "UGTableSection", "UGTableBarItem", "UGTableKit", "UGTableOption"}
local sources = {}
for _, file in ipairs(os.files(path.join(out, "generated", "*.m"))) do
    table.insert(sources, file)
end
for _, name in ipairs(runtime_model) do
    table.insert(sources, path.join(out, "runtime", copy.rewrite_name(name .. ".m", prefix)))
end
for _, file in ipairs(os.files(path.join(out, "stand_in", "*.m"))) do
    table.insert(sources, file)
end
table.insert(sources, path.join(TOY, "host", "shim", "UIKit", "UIKit.m"))
for _, file in ipairs(os.files(path.join(TOY, "app", "objc", "*.m"))) do
    table.insert(sources, file)
end
for _, file in ipairs(os.files(path.join(TOY, "host", "*.m"))) do
    table.insert(sources, file)
end

local binary = path.join(out, "toy-host")
local args = {"clang", "-fobjc-arc", "-Wno-protocol",
    "-I", path.join(out, "generated"), "-I", path.join(out, "runtime"),
    "-I", path.join(TOY, "host", "shim"), "-I", path.join(TOY, "app", "objc"), "-I", path.join(TOY, "host"),
    "-framework", "Foundation", "-framework", "CoreGraphics"}
for _, file in ipairs(sources) do
    table.insert(args, file)
end
table.insert(args, "-o")
table.insert(args, binary)
os.vrunv("xcrun", args)

local stdout = os.iorunv(binary, {})
io.write(stdout)

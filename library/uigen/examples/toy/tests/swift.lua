local TOY = path.absolute(path.join(os.scriptdir(), ".."))
local ROOT = path.absolute(path.join(TOY, "..", "..", "..", ".."))
local generate = import("library.uigen.generator.generate", {rootdir = ROOT})

local out = path.join(ROOT, "build", "uigen-toy-swift")
os.tryrm(out)
os.mkdir(out)
generate.generate(generate.settings_for(TOY, path.join(TOY, "uigen.json"), {output = out, generator = "swift"}))

local args = {"swiftc", "-parse"}
local generated = os.files(path.join(out, "*.swift"))
for _, file in ipairs(generated) do
    table.insert(args, file)
end
for _, file in ipairs(os.files(path.join(TOY, "app", "swift", "*.swift"))) do
    table.insert(args, file)
end
os.vrunv("xcrun", args)
os.tryrm(out)

io.write(string.format("uigen toy swift parse: %d generated and %d hand-written file(s) parse\n", #generated, #args - 2 - #generated))

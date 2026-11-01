local compose = import("compose", {rootdir = os.scriptdir()})
local ROOT = path.join(os.scriptdir(), "..", "..")

local world = compose.world()
local names = {}
for name in pairs(world.scenario) do
    names[#names + 1] = name
end
table.sort(names)
for _, name in ipairs(names) do
    local lines = {}
    for index, object in ipairs(world.scenario[name]) do
        lines[index] = compose.encode(object)
    end
    io.writefile(path.join(ROOT, "demo", "scenario", name .. ".jsonl"), table.concat(lines, "\n") .. "\n")
end
print(string.format("demo world: wrote %d composer files into demo/scenario", #names))

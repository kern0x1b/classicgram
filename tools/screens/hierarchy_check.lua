import("hierarchy", {rootdir = os.scriptdir()})

local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local BASE = "TGTableScreenController"

local files = hierarchy.tree_files(ROOT)
local found = hierarchy.collisions(files, BASE)
if #found > 0 then
    raise("a table controller subclass redeclares a property of " .. BASE .. ", rename it:\n" .. table.concat(found, "\n"))
end
print(string.format("table controller property check passed: %d source file(s)", #files))

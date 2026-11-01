local request_table = import("request_table", {rootdir = os.scriptdir()})
local mocked = import("mocked", {rootdir = os.scriptdir()})
local ROOT = path.join(os.scriptdir(), "..", "..")

local failures = {}

local function fail(message)
    failures[#failures + 1] = message
end

local function_names = request_table.functions(ROOT)
local mocked_names = mocked.names()
for _, message in ipairs(request_table.lint(function_names, mocked_names, request_table.definitions(ROOT))) do
    fail(message)
end

local planted = request_table.lint({"getMe", "logOut"}, {"getMe", "getChats"}, {"getMe", "close"})
if #planted ~= 3 then
    fail(string.format("the lint self-test found %d of 3 planted faults", #planted))
end

local entries = {}
for line in request_table.source(ROOT):gmatch("[^\n]+") do
    local name = line:match('^\t\t\t@"(%w+)": ')
    if name then
        entries[name] = (entries[name] or 0) + 1
    end
end
for _, name in ipairs(function_names) do
    if entries[name] ~= 1 then
        fail(string.format("the request table has %d entries for %s, want 1", entries[name] or 0, name))
    end
end
local entry_total = 0
for _, count in pairs(entries) do
    entry_total = entry_total + count
end
if entry_total ~= #function_names then
    fail(string.format("the request table has %d entries, the schema has %d functions", entry_total, #function_names))
end

if #failures > 0 then
    for _, message in ipairs(failures) do
        print("demo request check: " .. message)
    end
    os.exit(1)
end

print(string.format("demo request check: %d functions, %d mocked, %d explicit 501 entries", #function_names, #mocked_names, #function_names - #mocked_names))

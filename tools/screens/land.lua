local ONES = {[0]="", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"}
local TENS = {[2]="twenty", [3]="thirty", [4]="forty", [5]="fifty", [6]="sixty", [7]="seventy", [8]="eighty", [9]="ninety"}
local function words(n)
    if n < 20 then return ONES[n] end
    if n < 100 then
        local t, o = math.floor(n / 10), n % 10
        return o == 0 and TENS[t] or (TENS[t] .. "-" .. ONES[o])
    end
    local rest = n % 100
    return "one hundred" .. (rest == 0 and "" or (" and " .. words(rest)))
end
local function replace_once(text, old, new)
    local s, e = text:find(old, 1, true)
    assert(s, "missing: " .. old)
    return text:sub(1, s - 1) .. new .. text:sub(e + 1)
end
function main(...)
    local area, name = ...
    local key = area .. "/" .. name
    local selftest = io.readfile("tools/screens/selftest.lua")
    local lua_before = tonumber(selftest:match("#realScreens == (%d+),"))
    local previous = selftest:match("and ([%w_]+) are uigen TSX specs")
    assert(lua_before and previous, "selftest pattern")
    selftest = replace_once(selftest, "#realScreens == " .. lua_before .. ", \"the " .. words(lua_before) .. " Lua screens", "#realScreens == " .. (lua_before - 1) .. ", \"the " .. words(lua_before - 1) .. " Lua screens")
    selftest = replace_once(selftest, " and " .. previous .. " are uigen TSX specs", ", " .. previous .. " and " .. name .. " are uigen TSX specs")
    io.writefile("tools/screens/selftest.lua", selftest)
    local manifest_test = io.readfile("tests/uigen_golden/app_manifest_selftest.lua")
    local manifest_before = tonumber(manifest_test:match("#m.screens == (%d+),"))
    manifest_test = replace_once(manifest_test, "#m.screens == " .. manifest_before .. ", \"the app manifest lists the " .. words(manifest_before) .. " .tsx", "#m.screens == " .. (manifest_before + 1) .. ", \"the app manifest lists the " .. words(manifest_before + 1) .. " .tsx")
    io.writefile("tests/uigen_golden/app_manifest_selftest.lua", manifest_test)
    local convert = io.readfile("tools/screens/convert_selftest.lua")
    local s, e = convert:find('"}\nlocal migrated', 1, true)
    assert(s)
    convert = convert:sub(1, s - 1) .. '", "' .. key .. '"}\nlocal migrated' .. convert:sub(e + 1)
    io.writefile("tools/screens/convert_selftest.lua", convert)
    local app = io.readfile("uigen.app.json")
    local last_end
    local position = 1
    while true do
        local a, b = app:find('    "[%w_]+": {"%$ref": "screens/[^"]+"}', position)
        if not a then break end
        last_end = b
        position = b + 1
    end
    assert(last_end, "manifest entry")
    app = app:sub(1, last_end) .. ',\n    "' .. name .. '": {"$ref": "screens/' .. area .. '/' .. name .. '.tsx"}' .. app:sub(last_end + 1)
    io.writefile("uigen.app.json", app)
    local parity = io.readfile("library/uigen/docs/parity.md")
    local lines = {}
    for line in parity:gmatch("([^\n]*)\n") do
        if not line:startswith(key .. ": REFUSED") then
            lines[#lines + 1] = line
        end
    end
    io.writefile("library/uigen/docs/parity.md", table.concat(lines, "\n") .. "\n")
end

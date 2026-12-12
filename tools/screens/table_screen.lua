-- The pure part of the table screen gate: which view controllers own a
-- UITableView, and which of them have no generated controller and no entry in
-- the hand-made list. The gate (table_screen_gate.lua) reads the files; the
-- self-test (table_screen_selftest.lua) feeds it sources. Like hierarchy.lua,
-- the functions are globals of the module that import() returns.

SECTION = "## Hand-made screens"

-- A line that makes a class own a table: it creates one, or declares one as a
-- property or instance variable. A local variable that reads another
-- controller's table does not count.
function owns_table(line)
    if string.find(line, "UITableView alloc", 1, true) then
        return true
    end
    if string.match(line, "^@property.*UITableView") then
        return true
    end
    return string.find(line, "UITableView%s*%*_") ~= nil
end

-- Adds every *ViewController class of one source text to `found`:
-- { [class] = {super = <superclass>, file = rel, uses = bool} }.
-- A class is a table screen when its own @interface or @implementation block
-- owns a table, or when it subclasses UITableViewController.
function scan_text(found, rel, text)
    local current = nil
    for line in string.gmatch(text .. "\n", "(.-)\n") do
        local class = string.match(line, "^@interface%s+([%w_]+)") or string.match(line, "^@implementation%s+([%w_]+)")
        if class then
            current = class
            local super = string.match(line, "^@interface%s+[%w_]+%s*:%s*([%w_]+)")
            if super and string.sub(class, -14) == "ViewController" then
                found[class] = found[class] or {super = super, file = rel, uses = super == "UITableViewController"}
            end
        elseif string.match(line, "^@end") then
            current = nil
        elseif current and found[current] and owns_table(line) then
            found[current].uses = true
        end
    end
    return found
end

-- Table screens only: drops the classes that own no table.
function table_screens(found)
    local tables = {}
    for name, entry in pairs(found) do
        if entry.uses then
            tables[name] = entry
        end
    end
    return tables
end

-- Returns the hand-made class names listed in the docs section text, or nil
-- when the section is missing.
function hand_made_names(docs_text)
    local names = {}
    local start = string.find(docs_text, SECTION, 1, true)
    if not start then
        return nil
    end
    local body = string.sub(docs_text, start + #SECTION)
    local stop = string.find(body, "\n## ", 1, true)
    if stop then
        body = string.sub(body, 1, stop)
    end
    for name in string.gmatch(body, "`(TG[%w_]+ViewController)`") do
        names[name] = true
    end
    return names
end

-- Splits the table screens into those on a generated controller, those listed
-- as hand-made, and the violations (sorted text, one per screen).
function judge(tables, generated, hand_made)
    local names = {}
    for name in pairs(tables) do
        table.insert(names, name)
    end
    table.sort(names)
    local specced, listed, violations = 0, 0, {}
    for _, name in ipairs(names) do
        local entry = tables[name]
        if generated[entry.super] then
            specced = specced + 1
        elseif hand_made[name] then
            listed = listed + 1
        else
            table.insert(violations, entry.file .. ": " .. name .. " uses UITableView without a uigen spec (superclass " .. entry.super .. ")")
        end
    end
    return specced, listed, violations
end

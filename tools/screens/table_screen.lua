SECTION = "## Hand-made screens"

function owns_table(line)
    if string.find(line, "UITableView alloc", 1, true) then
        return true
    end
    if string.match(line, "^@property.*UITableView") then
        return true
    end
    return string.find(line, "UITableView%s*%*_") ~= nil
end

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

function table_screens(found)
    local tables = {}
    for name, entry in pairs(found) do
        if entry.uses then
            tables[name] = entry
        end
    end
    return tables
end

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

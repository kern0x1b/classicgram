SECTION = "## Hand-made screens"

UIKIT_CONTROLLERS = {
    UIViewController = true,
    UITableViewController = true,
    UITabBarController = true,
    UINavigationController = true,
    UISplitViewController = true,
    UIPageViewController = true,
    UICollectionViewController = true,
}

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
            if super and (UIKIT_CONTROLLERS[super] or string.sub(class, -14) == "ViewController") then
                found[class] = found[class] or {super = super, file = rel, uses = super == "UITableViewController",
                    uikit = UIKIT_CONTROLLERS[super] == true}
            end
        elseif string.match(line, "^@end") then
            current = nil
        elseif current and found[current] and owns_table(line) then
            found[current].uses = true
        end
    end
    return found
end

function screens(found)
    local result = {}
    for name, entry in pairs(found) do
        if entry.uses or entry.uikit then
            result[name] = entry
        end
    end
    return result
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
    for name in string.gmatch(body, "\n%- `([%w_]+)`") do
        names[name] = true
    end
    return names
end

function judge(found_screens, generated, hand_made)
    local names = {}
    for name in pairs(found_screens) do
        table.insert(names, name)
    end
    table.sort(names)
    local specced, listed, violations = 0, 0, {}
    for _, name in ipairs(names) do
        local entry = found_screens[name]
        if generated[entry.super] then
            specced = specced + 1
        elseif hand_made[name] then
            listed = listed + 1
        else
            local what = entry.uses and "uses UITableView" or "is a view controller"
            table.insert(violations, entry.file .. ": " .. name .. " " .. what .. " without a uigen spec (superclass " .. entry.super .. ")")
        end
    end
    return specced, listed, violations
end

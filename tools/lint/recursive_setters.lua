import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local SETTER = [[-\s*\(void\)set([A-Z]\w*):\s*\([^)]*\)\s*\w+\s*\{]]

local function body_after(text, start)
    local hit = regex.decode(text)
    local depth, i = 1, start + 1
    while i <= hit.n and depth > 0 do
        local c = hit.cps[i]
        if c == 123 then
            depth = depth + 1
        elseif c == 125 then
            depth = depth - 1
        end
        i = i + 1
    end
    return regex.slice(text, start, i - 1)
end

local function offenders()
    local found = {}
    for _, file in ipairs(tree.walk(tree.src(), nil, {})) do
        local text = tree.read(file)
        for _, m in ipairs(regex.finditer(SETTER, text, "")) do
            local prop = regex.group(m, 1)
            local lower = prop:sub(1, 1):lower() .. prop:sub(2)
            local body = body_after(text, m.stop)
            if regex.search("self\\." .. lower .. "\\s*=(?!=)", body, "") then
                found[#found + 1] = {path = tree.relative(file), line = tree.line_at(text, m.start), prop = prop}
            end
        end
    end
    return found
end

function main()
    local found = offenders()
    if #found == 0 then
        print("lint-recursive-setters: no setter assigns through its own property")
        return 0
    end
    print(string.format("lint-recursive-setters: %d setter(s) call themselves; each one ends the process with a stack overflow the first time it runs", #found))
    for _, entry in ipairs(found) do
        print(string.format("  %s:%d set%s: assigns self.%s%s", entry.path, entry.line, entry.prop,
            entry.prop:sub(1, 1):lower(), entry.prop:sub(2)))
    end
    return 1
end

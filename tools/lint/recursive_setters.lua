import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local SETTER = [[-\s*\(void\)set([A-Z]\w*):\s*\([^)]*\)\s*\w+\s*\{]]

local function body_after(text, start)
    local hit = regex.decode(text)
    local depth, i = 1, start + 1
    while i <= hit.n and depth > 0 do
        local c = hit.cps[i]
        if c == 123 then depth = depth + 1 elseif c == 125 then depth = depth - 1 end
        i = i + 1
    end
    return regex.slice(text, start, i - 1)
end

function main()
    local found = {}
    for _, file in ipairs(tree.walk(tree.src(), nil, {})) do
        local text = tree.read(file)
        for _, m in ipairs(regex.finditer(SETTER, text, "")) do
            local prop = regex.group(m, 1)
            local lower = prop:sub(1, 1):lower() .. prop:sub(2)
            if regex.search("self\\." .. lower .. "\\s*=(?!=)", body_after(text, m.stop), "") then
                found[#found + 1] = {path = tree.relative(file), line = tree.line_at(text, m.start), prop = prop, lower = lower}
            end
        end
    end
    if #found == 0 then
        print("lint-recursive-setters: no setter assigns through its own property")
        return 0
    end
    print(string.format("lint-recursive-setters: %d setter(s) call themselves; each one ends the process with a stack overflow the first time it runs", #found))
    for _, entry in ipairs(found) do
        print(string.format("  %s:%d set%s: assigns self.%s", entry.path, entry.line, entry.prop, entry.lower))
    end
    return 1
end

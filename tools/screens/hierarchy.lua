local function property_name(line)
    local rest = string.match(line, "^@property%s*(.*)$")
    if string.sub(rest, 1, 1) == "(" then
        local _, close = string.find(rest, "%b()")
        rest = string.sub(rest, close + 1)
    end
    local declaration = string.match(rest, "^(.-);")
    if not declaration then
        return nil
    end
    return string.match(declaration, "%(%^([%w_]+)%)") or string.match(declaration, "([%w_]+)%s*$")
end

local function scan(file)
    local supers, owned = {}, {}
    local current = nil
    for line in string.gmatch(file.text .. "\n", "(.-)\n") do
        local class, rest = string.match(line, "^@interface%s+([%w_]+)%s*(.*)$")
        if class then
            current = class
            owned[class] = owned[class] or {}
            local super = string.match(rest, "^:%s*([%w_]+)")
            if super then
                supers[class] = super
            end
        elseif string.match(line, "^@end") then
            current = nil
        elseif current and string.match(line, "^@property") then
            local name = property_name(line)
            if name then
                table.insert(owned[current], {name = name, file = file.name})
            end
        end
    end
    return supers, owned
end

function tree_files(root)
    local files = {}
    for _, pattern in ipairs({path.join(root, "src", "**.h"), path.join(root, "src", "**.m")}) do
        for _, file in ipairs(os.files(pattern) or {}) do
            table.insert(files, {name = path.relative(file, root), text = io.readfile(file)})
        end
    end
    table.sort(files, function (a, b) return a.name < b.name end)
    return files
end

function collisions(files, base)
    local supers, owned = {}, {}
    for _, file in ipairs(files) do
        local file_supers, file_owned = scan(file)
        for class, super in pairs(file_supers) do
            supers[class] = super
        end
        for class, props in pairs(file_owned) do
            owned[class] = owned[class] or {}
            for _, prop in ipairs(props) do
                table.insert(owned[class], prop)
            end
        end
    end

    local function in_tree(class)
        local ancestor = class
        while ancestor do
            if ancestor == base then
                return true
            end
            ancestor = supers[ancestor]
        end
        return false
    end

    local classes = {}
    for class in pairs(owned) do
        table.insert(classes, class)
    end
    table.sort(classes)

    local found = {}
    for _, class in ipairs(classes) do
        if class ~= base and in_tree(class) then
            local ancestor = supers[class]
            while ancestor and in_tree(ancestor) do
                local names = {}
                for _, prop in ipairs(owned[ancestor] or {}) do
                    names[prop.name] = true
                end
                for _, prop in ipairs(owned[class]) do
                    if names[prop.name] then
                        table.insert(found, prop.file .. ": " .. class .. " declares property '" .. prop.name ..
                            "', which " .. ancestor .. " also declares")
                    end
                end
                ancestor = supers[ancestor]
            end
        end
    end
    return found
end

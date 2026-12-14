import("tree", {rootdir = os.scriptdir()})

local IMAGES = path.join(tree.src(), "Resources", "images")

local function available()
    local names = {}
    for _, file in ipairs(os.files(path.join(IMAGES, "*"))) do names[path.filename(file)] = true end
    return names
end

local function literals(file)
    local found = {}
    local number = 0
    for line in io.lines(file) do
        number = number + 1
        for name in line:gmatch('imageNamed:@"([^"]+)"') do
            found[#found + 1] = {name = name, line = number}
        end
    end
    return found
end

function main()
    if not os.isdir(IMAGES) then
        io.stderr:write("lint-image-refs: " .. IMAGES .. " is missing\n")
        return 1
    end
    local names = available()
    local missing = {}
    for _, file in ipairs(os.files(path.join(tree.src(), "**.m"))) do
        for _, ref in ipairs(literals(file)) do
            if not names[ref.name] and not names[ref.name .. ".png"] then
                missing[#missing + 1] = string.format("  %s:%d %s", file, ref.line, ref.name)
            end
        end
    end
    if #missing > 0 then
        print(string.format("lint-image-refs: %d imageNamed: literal(s) have no artwork in the bundle; imageNamed: returns nil for these", #missing))
        for _, line in ipairs(missing) do print(line) end
        return 1
    end
    print("lint-image-refs: every imageNamed: literal has its artwork")
    return 0
end

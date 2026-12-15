import("tree", {rootdir = os.scriptdir()})

local IMAGES = path.join(tree.src(), "Resources", "images")
local INFO_PLIST = path.join(tree.src(), "Resources", "Info.plist")

local REFERENCE_ROOTS = {"src", "library", "tests", "demo", "screens", path.join("tools", "screens"), path.join("tools", "demo")}
local REFERENCE_EXTENSIONS = {".m", ".mm", ".h", ".c", ".lua", ".tsx"}

local DERIVED_SUFFIXES = {"_Highlighted", "_Pressed", "_Selected", "_High", "_High_Selected", "_LeftHighlighted", "_RightHighlighted"}

local function base_of(name)
    local base = name:gsub("%.png$", "")
    base = base:gsub("@2x", "")
    return base
end

local function available()
    local files = {}
    for _, pattern in ipairs({"*.png", "*.jpg"}) do
        for _, file in ipairs(os.files(path.join(IMAGES, pattern))) do
            table.insert(files, path.filename(file))
        end
    end
    return files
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

local function quoted_strings(file)
    local found = {}
    for line in io.lines(file) do
        for text in line:gmatch('"([^"\n]+)"') do
            found[#found + 1] = text
        end
        for text in line:gmatch("<string>([^<]+)</string>") do
            found[#found + 1] = text
        end
    end
    return found
end

local function reference_index()
    local exact, prefixes, stems = {}, {}, {}
    local function add(text)
        local base = base_of(text)
        exact[base] = true
        local prefix = base:match("^(.-)%%")
        if prefix and prefix ~= "" then prefixes[prefix] = true end
        if base:sub(-1) == "_" then stems[base] = true end
    end
    for _, root in ipairs(REFERENCE_ROOTS) do
        for _, file in ipairs(tree.walk(path.join(tree.root(), root), REFERENCE_EXTENSIONS, {"Resources", "build"})) do
            for _, text in ipairs(quoted_strings(file)) do add(text) end
        end
    end
    for _, text in ipairs(quoted_strings(INFO_PLIST)) do add(text) end
    return {exact = exact, prefixes = prefixes, stems = stems}
end

local function is_referenced(index, base)
    if index.exact[base] then return true end
    for _, suffix in ipairs(DERIVED_SUFFIXES) do
        if base:sub(-#suffix) == suffix and index.exact[base:sub(1, #base - #suffix)] then return true end
    end
    for prefix in pairs(index.prefixes) do
        if base:sub(1, #prefix) == prefix then return true end
    end
    for stem in pairs(index.stems) do
        if base:sub(1, #stem) == stem then return true end
    end
    for text in pairs(index.exact) do
        if #text > 0 and base:sub(1, #text) == text and base:sub(#text + 1):match("^%d+$") then return true end
    end
    return false
end

function main()
    if not os.isdir(IMAGES) then
        io.stderr:write("lint-image-refs: " .. IMAGES .. " is missing\n")
        return 1
    end
    local names = {}
    for _, name in ipairs(available()) do names[name] = true end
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
    local index = reference_index()
    local unreferenced = {}
    for _, name in ipairs(available()) do
        if not is_referenced(index, base_of(name)) then
            unreferenced[#unreferenced + 1] = string.format("  %s", name)
        end
    end
    if #unreferenced > 0 then
        print(string.format("lint-image-refs: %d artwork file(s) in the bundle are never loaded; delete them or reference them", #unreferenced))
        for _, line in ipairs(unreferenced) do print(line) end
        return 1
    end
    print("lint-image-refs: every imageNamed: literal has its artwork, and every artwork file is loaded")
    return 0
end

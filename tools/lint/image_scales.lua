import("tree", {rootdir = os.scriptdir()})

local IMAGES = path.join(tree.src(), "Resources", "images")

local function listing(dir)
    local names = {}
    for _, file in ipairs(os.files(path.join(dir, "*"))) do names[path.filename(file)] = true end
    for _, folder in ipairs(os.dirs(path.join(dir, "*"))) do names[path.filename(folder)] = true end
    return names
end

local function launch_image(base)
    return base:find("^Default") ~= nil or base:find("^LaunchImage") ~= nil
end

function main()
    if not os.isdir(IMAGES) then
        io.stderr:write("lint-image-scales: " .. IMAGES .. " is missing\n")
        return 1
    end
    local names = listing(IMAGES)
    local missing = {}
    for _, name in ipairs(tree.sorted(names)) do
        if name:sub(-7) == "@2x.png" then
            local base = name:sub(1, -8)
            if not launch_image(base) and not names[base .. ".png"] then missing[#missing + 1] = base end
        end
    end
    if #missing > 0 then
        print(string.format("lint-image-scales: no @1x artwork for %d image(s); a non-retina device draws at scale 1 and imageNamed: returns nil for these", #missing))
        for _, base in ipairs(missing) do print(string.format("  %s@2x.png without %s.png", base, base)) end
        return 1
    end
    print("lint-image-scales: every image ships @1x and @2x")
    return 0
end

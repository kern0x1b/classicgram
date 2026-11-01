local root = path.join(os.scriptdir(), "..")
local copy = import("generator.copy", {rootdir = path.join(root, "uigen")})
local read = import("uibind.read", {rootdir = root})
local check = import("uibind.check", {rootdir = root})
local emit = import("uibind.emit", {rootdir = root})

local function write_if_changed(file, text)
    if os.isfile(file) and io.readfile(file, {encoding = "binary"}) == text then
        return
    end
    io.writefile(file, text, {encoding = "binary"})
end

function generate(root, out, prefix, screens)
    local config = read.read_json(path.join(root, "uibind.json"))
    if config.prefix ~= prefix then
        raise("uibind: uibind.json names prefix " .. tostring(config.prefix) .. ", the build uses " .. prefix)
    end
    local seam = read.read_json(path.join(root, config.seam))
    local by_stem = {}
    for _, screen in ipairs(screens) do
        by_stem[screen.stem] = screen
    end
    local bindings = os.files(path.join(root, "screens", "*", "*.bind.ts"))
    table.sort(bindings)
    for _, file in ipairs(bindings) do
        local stem = (path.basename(file):gsub("%.bind%.ts$", ""))
        local screen = by_stem[stem]
        if not screen then
            raise("uibind: " .. file .. " has no screen spec " .. stem .. ".tsx")
        end
        local plan = check.check_binding(read.read_binding(file), seam, screen, root)
        local files, notes = emit.emit_screen(plan, screen, seam, config)
        for name, content in pairs(files) do
            write_if_changed(path.join(out, copy.rewrite_name(name, prefix)), copy.rewrite_text(content, prefix))
        end
        print("uibind: " .. stem .. " hooks: " .. table.concat(notes.hooks, ", ") .. "; unbound: " .. table.concat(notes.unbound, ", "))
    end
end

local engine = import("template.engine", {rootdir = path.join(os.scriptdir(), "..")})

local SET = nil
local OVERRIDE = nil

local function read(file)
    return io.readfile(file, {encoding = "binary"})
end

local function resolve(name)
    if OVERRIDE then
        local override = path.join(OVERRIDE, name .. ".tmpl")
        if os.isfile(override) then
            return override
        end
    end
    local file = path.join(SET, name .. ".tmpl")
    if os.isfile(file) then
        return file
    end
    return nil
end

local function loader(name)
    local file = resolve(name)
    if file then
        return read(file), file
    end
    return nil
end

function configure(set_dir, override_dir)
    SET = set_dir
    OVERRIDE = override_dir
end

function file(name, data)
    local source = resolve(name)
    if not source then
        raise("uigen: no template named " .. name .. " in " .. tostring(SET))
    end
    return engine.render(read(source), data, loader, source)
end

function fragment(name, data)
    return (file(name, data):gsub("\n$", ""))
end

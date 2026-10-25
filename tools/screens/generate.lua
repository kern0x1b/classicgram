import("describe", {rootdir = os.scriptdir()})
import("emit", {rootdir = os.scriptdir()})

local ENGLISH = path.join("src", "Resources", "Localization", "en.lproj", "Localizable.strings")

local function write_if_changed(file, content)
    if os.isfile(file) and io.readfile(file) == content then
        return false
    end
    io.writefile(file, content)
    return true
end

local function build_outputs(root)
    local english = describe.english_table(io.readfile(path.join(root, ENGLISH)))
    local screens_dir = path.join(root, "screens")
    local files = os.files(path.join(screens_dir, "*.lua"))
    table.sort(files)
    local outputs = {}
    for _, file in ipairs(files) do
        local name = path.basename(file)
        local module = import(name, {rootdir = screens_dir})
        if module.description == nil then
            raise("screens/" .. name .. ".lua must define description()")
        end
        local model = describe.screen(name, module.description(), english)
        outputs[model.class .. ".h"] = emit.header(model)
        outputs[model.class .. ".m"] = emit.implementation(model)
    end
    return outputs, #files
end

function generate(root, out_dir)
    local outputs, count = build_outputs(root)
    os.mkdir(out_dir)
    local written, removed = 0, 0
    for file, content in pairs(outputs) do
        if write_if_changed(path.join(out_dir, file), content) then
            written = written + 1
        end
    end
    for _, existing in ipairs(os.files(path.join(out_dir, "*"))) do
        if not outputs[path.filename(existing)] then
            os.rm(existing)
            removed = removed + 1
        end
    end
    return {screens = count, written = written, removed = removed}
end

function main(out_dir)
    local root = path.absolute(path.join(os.scriptdir(), "..", ".."))
    local target = path.absolute(out_dir or path.join(root, "build", "generated", "screens"))
    local result = generate(root, target)
    print(string.format("generated %d screen(s) into %s (%d written, %d removed)",
        result.screens, target, result.written, result.removed))
end

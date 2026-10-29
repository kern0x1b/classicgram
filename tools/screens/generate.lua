import("describe", {rootdir = os.scriptdir()})
import("emit", {rootdir = os.scriptdir()})
import("library", {rootdir = os.scriptdir()})
import("registry", {rootdir = os.scriptdir()})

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
    local lib = library.load_library(root)
    if lib.tokens.fidelity == nil then
        raise("tokens/fidelity.lua is missing, the screens name their fidelity presets there")
    end
    local presets = describe.fidelity_presets(lib.tokens.fidelity)
    local types = describe.type_index(io.readfile(path.join(root, "tdlib", "td_api.tl")))
    local outputs, controllers, count = {}, {}, 0
    for _, entry in ipairs(library.screens(root)) do
        local context = "screens/" .. entry.area .. ".lua"
        local source = library.expand(entry.description, lib, context)
        local model = describe.screen(entry.name, source, english, presets, types)
        outputs[model.class .. ".h"] = emit.header(model)
        outputs[model.class .. ".m"] = emit.implementation(model)
        if not model.style_getter then
            controllers[model.class .. "Controller.h"] = emit.controller_header(model)
            controllers[model.class .. "Controller.m"] = emit.controller_implementation(model)
        end
        count = count + 1
    end
    for _, name in ipairs(library.unused(lib)) do
        raise("components/" .. name .. ".lua is used by no screen, remove it or use it")
    end
    for _, entry in ipairs(registry.entries(root)) do
        if outputs[entry.class .. ".h"] then
            raise("registry/custom.lua lists " .. entry.class .. ", which is also a generated screen")
        end
    end
    return outputs, controllers, count
end

local function write_outputs(out_dir, outputs)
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
    return written, removed
end

function generate(root, out_dir)
    local outputs, _, count = build_outputs(root)
    local written, removed = write_outputs(out_dir, outputs)
    return {screens = count, written = written, removed = removed}
end

function generate_controllers(root, out_dir)
    local _, controllers = build_outputs(root)
    local files = 0
    for _ in pairs(controllers) do
        files = files + 1
    end
    local written, removed = write_outputs(out_dir, controllers)
    return {files = files, written = written, removed = removed}
end

function generate_registry(root, out_dir)
    local list = registry.entries(root)
    local written, removed = write_outputs(out_dir, registry.outputs(list))
    return {classes = #list, written = written, removed = removed}
end

function main(out_dir)
    local root = path.absolute(path.join(os.scriptdir(), "..", ".."))
    local target = path.absolute(out_dir or path.join(root, "build", "generated", "screens"))
    local result = generate(root, target)
    print(string.format("generated %d screen(s) into %s (%d written, %d removed)",
        result.screens, target, result.written, result.removed))
    local registry_target = path.join(path.directory(target), "registry")
    local listed = generate_registry(root, registry_target)
    print(string.format("registered %d custom screen(s) into %s (%d written, %d removed)",
        listed.classes, registry_target, listed.written, listed.removed))
    local controller_target = path.join(path.directory(target), "screen_controllers")
    local hosts = generate_controllers(root, controller_target)
    print(string.format("generated %d screen controller file(s) into %s (%d written, %d removed)",
        hosts.files, controller_target, hosts.written, hosts.removed))
end

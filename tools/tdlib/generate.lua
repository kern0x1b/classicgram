import("schema", {rootdir = os.scriptdir()})
import("model", {rootdir = os.scriptdir()})
import("emit", {rootdir = os.scriptdir()})
import("pin", {rootdir = os.scriptdir()})
import("strict", {rootdir = os.scriptdir()})
import("repository", {rootdir = os.scriptdir()})
import("repository_spec", {rootdir = os.scriptdir()})
import("routing", {rootdir = os.scriptdir()})
import("route_spec", {rootdir = os.scriptdir()})
import("dispatching", {rootdir = os.scriptdir()})

local CHUNK = 50

local function write_if_changed(file, content)
    if os.isfile(file) and io.readfile(file) == content then
        return false
    end
    io.writefile(file, content)
    return true
end

local function chunk_text(units, index)
    local imports, seen = {'#import "TDRuntime.h"', '#import "TDStrictDecode.h"'}, {}
    local bodies = {}
    for _, unit in ipairs(units) do
        for _, name in ipairs(unit.imports) do
            if not seen[name] then
                seen[name] = true
            end
        end
        table.insert(bodies, unit.body)
    end
    local names = {}
    for name in pairs(seen) do
        table.insert(names, name)
    end
    table.sort(names)
    for _, name in ipairs(names) do
        table.insert(imports, string.format('#import "%s.h"', name))
    end
    return table.concat(imports, "\n") .. "\n\n" .. table.concat(bodies, "\n")
end

function generate(schema_path, out_dir, options)
    options = options or {}
    local xmake_lua = options.xmake_lua or path.join(path.directory(path.directory(schema_path)), "xmake.lua")
    local problem = pin.verify(schema_path, xmake_lua)
    if problem then
        raise(problem)
    end
    local parsed = schema.parse(io.readfile(schema_path))
    local m = model.build(parsed)
    model.select_roots(m, options)

    local outputs = {}
    local units = {}
    local registry_pairs = {}

    local class_names, members_by_class = model.included_classes(m)
    for _, class_name in ipairs(class_names) do
        local objc = m.class_class[class_name]
        outputs[objc .. ".h"] = emit.abstract_header(m, class_name, members_by_class[class_name])
        table.insert(units, {name = objc, imports = {objc}, body = emit.abstract_implementation(m, class_name, members_by_class[class_name])})
    end

    for _, item in ipairs(model.included_constructors(m)) do
        local objc = m.ctor_class[item.name]
        local header_text, header_fields = emit.header(m, item, false)
        outputs[objc .. ".h"] = header_text
        local body = emit.implementation(m, item, false)
        local imports = emit.referenced_headers(header_fields, objc)
        table.insert(imports, objc)
        table.insert(units, {name = objc, imports = imports, body = body})
        if m.decode[item.name] then
            table.insert(registry_pairs, {item.name, objc})
        end
    end

    for _, item in ipairs(m.functions) do
        local objc = m.fn_class[item.name]
        local header_text, header_fields = emit.header(m, item, true)
        outputs[objc .. ".h"] = header_text
        local body = emit.implementation(m, item, true)
        local imports = emit.referenced_headers(header_fields, objc)
        table.insert(imports, objc)
        table.insert(imports, model.element_class(m, model.parse_type(item.result).element))
        table.insert(units, {name = objc, imports = imports, body = body})
    end

    table.sort(units, function(a, b)
        return a.name < b.name
    end)
    table.sort(registry_pairs, function(a, b)
        return a[1] < b[1]
    end)

    local index = 0
    for first = 1, #units, CHUNK do
        local slice = {}
        for position = first, math.min(first + CHUNK - 1, #units) do
            table.insert(slice, units[position])
        end
        outputs[string.format("TDGenerated%03d.m", index)] = chunk_text(slice, index)
        index = index + 1
    end
    outputs["TDRegistry.m"] = emit.registry(m, registry_pairs)
    outputs["TDStrictDecode.h"] = strict.strict_header()
    outputs["TDStrictDecode.m"] = strict.strict_implementation()
    outputs["TGClient+TDSenders.h"] = emit.senders_header(m)
    outputs["TDObject+TypeName.h"] = emit.type_name_header()
    outputs["TDObject+TypeName.m"] = emit.type_name_implementation()
    local repositories = repository.files(m, repository_spec.spec(), routing.group_map(route_spec.spec()))
    for file, content in pairs(repositories) do
        outputs[file] = content
    end

    local headers = {}
    for file in pairs(outputs) do
        if file:sub(-2) == ".h" and not file:find("^TGClient%+") then
            table.insert(headers, file)
        end
    end
    table.sort(headers)
    outputs["TDLib.h"] = emit.umbrella(headers)
    for file, content in pairs(routing.files(m, route_spec.spec())) do
        outputs[file] = content
    end
    for file, content in pairs(dispatching.files(route_spec.spec())) do
        outputs[file] = content
    end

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
    if options.senders_dir then
        os.mkdir(options.senders_dir)
        write_if_changed(path.join(options.senders_dir, "TGClient+TDSenders.m"), emit.senders_implementation(m))
    end
    if options.fixtures_dir then
        os.mkdir(options.fixtures_dir)
        write_if_changed(path.join(options.fixtures_dir, "TDFixtures.h"), emit.fixtures_header())
        write_if_changed(path.join(options.fixtures_dir, "TDFixtures.m"), emit.fixtures_implementation(m))
    end
    return {files = #table.keys(outputs), written = written, removed = removed, classes = #units, decoded = #registry_pairs}
end

function main(schema_path, out_dir, ...)
    local options = {}
    for _, argument in ipairs({...}) do
        if argument == "--bots" then
            options.bots = true
        end
    end
    local result = generate(schema_path, out_dir, options)
    print(string.format("generated %d classes in %d files (%d written, %d removed), %d decodable types", result.classes, result.files, result.written, result.removed, result.decoded))
end

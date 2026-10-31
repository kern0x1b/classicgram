import("model", {rootdir = os.scriptdir()})
import("schema", {rootdir = os.scriptdir()})
import("repository_spec", {rootdir = os.scriptdir()})

local ROUTE = path.join("src", "TDLibClient", "TGUpdateRoute.m")

local function sorted_keys(map)
    local keys = {}
    for key in pairs(map) do
        table.insert(keys, key)
    end
    table.sort(keys)
    return keys
end

local function field_named(item, name)
    for _, field in ipairs(item.fields) do
        if field.name == name then
            return field
        end
    end
    return nil
end

local function update_items(m)
    local items = {}
    for _, item in ipairs(m.parsed.constructors) do
        if item.result == "Update" and m.decode[item.name] then
            table.insert(items, item)
        end
    end
    table.sort(items, function(a, b)
        return a.name < b.name
    end)
    return items
end

function parse_routes(text)
    local groups, pending = {}, {}
    for line in (text .. "\n"):gmatch("(.-)\n") do
        local label = line:match("case TDUpdateKind(%w+):")
        if label then
            table.insert(pending, label)
        end
        local group = line:match("return TGUpdateGroup(%w+);")
        if group then
            for _, name in ipairs(pending) do
                groups[name] = group
            end
            pending = {}
        end
    end
    return groups
end

local function candidate_for(m, spec, item)
    local found = nil
    for _, key in ipairs(sorted_keys(spec.entities)) do
        local entry = spec.entities[key]
        local ctor = m.parsed.by_name[entry.ctor]
        local id_field = field_named(item, entry.id)
        local candidate = nil
        if id_field and id_field.type == "int53" then
            local steps = {}
            for _, field in ipairs(item.fields) do
                local target = field_named(ctor, field.name)
                if field.name ~= entry.id and target and target.type == field.type then
                    table.insert(steps, {
                        source = field,
                        target = target,
                        keep_when_empty = (entry.keep_when_empty or {})[field.name] == true,
                    })
                end
            end
            if #steps > 0 then
                candidate = {mode = "patch", steps = steps}
            end
        else
            for _, field in ipairs(item.fields) do
                if field.type == entry.ctor then
                    candidate = {mode = "replace", source = field}
                end
            end
        end
        if candidate then
            if found then
                raise(string.format("feature-repository: %s matches both %s and %s", item.name, found.entity, key))
            end
            candidate.entity = key
            candidate.entry = entry
            candidate.item = item
            found = candidate
        end
    end
    return found
end

function plan(m, spec, routes)
    local generated, seen = {}, {}
    for _, item in ipairs(update_items(m)) do
        local label = model.capitalize(item.name)
        local group = routes[label]
        if not group then
            raise(string.format("feature-repository: %s is not routed by %s; route it to a group or to TGUpdateGroupIgnored", item.name, ROUTE))
        end
        local candidate = candidate_for(m, spec, item)
        if spec.excluded[item.name] then
            seen[item.name] = true
            if not candidate then
                raise(string.format("feature-repository: %s is excluded in the spec but matches no entity; remove it", item.name))
            end
        elseif candidate then
            local declared = spec.ignored[item.name] ~= nil
            if declared then
                seen[item.name] = true
                if group ~= "Ignored" then
                    raise(string.format("feature-repository: %s is declared ignored but %s routes it to TGUpdateGroup%s", item.name, ROUTE, group))
                end
            else
                if group == "Ignored" then
                    raise(string.format("feature-repository: %s matches %s and is routed to TGUpdateGroupIgnored, but is neither generated nor declared ignored in tools/tdlib/repository_spec.lua", item.name, candidate.entity))
                end
                generated[candidate.entity] = generated[candidate.entity] or {}
                table.insert(generated[candidate.entity], candidate)
            end
        end
    end
    for _, name in ipairs(sorted_keys(spec.ignored)) do
        if not seen[name] then
            raise(string.format("feature-repository: %s is declared ignored in the spec but matches no entity; remove it", name))
        end
    end
    return generated
end

local function method_stem(candidate)
    return "apply" .. model.capitalize((candidate.item.name:gsub("^update", "")))
end

local function type_of(m, item)
    return m.ctor_class[item.name]
end

local function with_call(target, receiver, value)
    return string.format("[%s with%s:%s]", receiver, model.capitalize(model.property_name(target.name)), value)
end

local function accessor(source)
    return "update." .. model.property_name(source.name)
end

local function patch_body(candidate, objc, param)
    local steps = candidate.steps
    if #steps == 1 and not steps[1].keep_when_empty then
        return {string.format("\treturn %s;", with_call(steps[1].target, param, accessor(steps[1].source)))}
    end
    local lines = {string.format("\t%s *changed = %s;", objc, param)}
    for _, step in ipairs(steps) do
        local statement = string.format("changed = %s;", with_call(step.target, "changed", accessor(step.source)))
        if step.keep_when_empty then
            table.insert(lines, string.format("\tif (%s.count)", accessor(step.source)))
            table.insert(lines, "\t\t" .. statement)
        else
            table.insert(lines, "\t" .. statement)
        end
    end
    table.insert(lines, "\treturn changed;")
    return lines
end

local function body_of(candidate, objc, param)
    if candidate.mode == "patch" then
        return patch_body(candidate, objc, param)
    end
    return {string.format("\treturn %s;", accessor(candidate.source))}
end

local function signature(m, candidate, objc, nullable)
    local entity = model.capitalize(candidate.entry.ctor)
    return string.format("+ (%s *)%s:(%s *)update to%s:(%s%s *)%s", objc, method_stem(candidate), type_of(m, candidate.item),
        entity, nullable, objc, candidate.entry.ctor)
end

local function header_text(m, entry, candidates)
    local objc = m.ctor_class[entry.ctor]
    local repository = "TD" .. model.capitalize(entry.ctor) .. "Repository"
    local imports = {["TDUpdate.h"] = true, [objc .. ".h"] = true}
    local declarations = {}
    for _, candidate in ipairs(candidates) do
        imports[type_of(m, candidate.item) .. ".h"] = true
        local nullable = candidate.mode == "replace" and "nullable " or ""
        table.insert(declarations, signature(m, candidate, objc, nullable) .. ";")
    end
    local names = sorted_keys(imports)
    local lines = {"#import <Foundation/Foundation.h>"}
    for _, name in ipairs(names) do
        table.insert(lines, string.format('#import "%s"', name))
    end
    table.insert(lines, "")
    table.insert(lines, string.format("@interface %s : NSObject", repository))
    table.insert(lines, "")
    for _, declaration in ipairs(declarations) do
        table.insert(lines, declaration)
    end
    table.insert(lines, "")
    table.insert(lines, string.format("+ (nullable %s *)applyUpdate:(TDUpdate *)update to%s:(%s *)%s;", objc,
        model.capitalize(entry.ctor), objc, entry.ctor))
    table.insert(lines, "+ (BOOL)patches:(TDUpdate *)update;")
    table.insert(lines, "")
    table.insert(lines, "@end")
    return table.concat(lines, "\n") .. "\n"
end

local function implementation_text(m, entry, candidates)
    local objc = m.ctor_class[entry.ctor]
    local repository = "TD" .. model.capitalize(entry.ctor) .. "Repository"
    local lines = {string.format('#import "%s.h"', repository), "", string.format("@implementation %s", repository), ""}
    for _, candidate in ipairs(candidates) do
        local nullable = candidate.mode == "replace" and "nullable " or ""
        table.insert(lines, signature(m, candidate, objc, nullable) .. " {")
        for _, line in ipairs(body_of(candidate, objc, entry.ctor)) do
            table.insert(lines, line)
        end
        table.insert(lines, "}")
        table.insert(lines, "")
    end
    local dispatch = {string.format("+ (nullable %s *)applyUpdate:(TDUpdate *)update to%s:(%s *)%s {", objc,
        model.capitalize(entry.ctor), objc, entry.ctor), "\tswitch (update.kind) {"}
    local patches = {"+ (BOOL)patches:(TDUpdate *)update {", "\tswitch (update.kind) {"}
    local matched, unmatched = {}, {"\t\tcase TDUpdateKindUnknown:"}
    for _, candidate in ipairs(candidates) do
        local kind = "TDUpdateKind" .. model.capitalize(candidate.item.name)
        matched[candidate.item.name] = true
        table.insert(dispatch, string.format("\t\tcase %s:", kind))
        table.insert(dispatch, string.format("\t\t\treturn [self %s:(%s *)update to%s:%s];", method_stem(candidate),
            type_of(m, candidate.item), model.capitalize(entry.ctor), entry.ctor))
        table.insert(patches, string.format("\t\tcase %s:", kind))
        table.insert(patches, "\t\t\treturn YES;")
    end
    for _, item in ipairs(update_items(m)) do
        if not matched[item.name] then
            table.insert(unmatched, string.format("\t\tcase TDUpdateKind%s:", model.capitalize(item.name)))
        end
    end
    for _, block in ipairs({dispatch, patches}) do
        for _, line in ipairs(unmatched) do
            table.insert(block, line)
        end
        table.insert(block, block == dispatch and "\t\t\treturn nil;" or "\t\t\treturn NO;")
        table.insert(block, "\t}")
        table.insert(block, "}")
        table.insert(block, "")
    end
    for _, line in ipairs(dispatch) do
        table.insert(lines, line)
    end
    for _, line in ipairs(patches) do
        table.insert(lines, line)
    end
    table.insert(lines, "@end")
    return table.concat(lines, "\n") .. "\n"
end

function files(m, spec, routes)
    local generated = plan(m, spec, routes)
    local out = {}
    for _, key in ipairs(sorted_keys(spec.entities)) do
        local entry = spec.entities[key]
        local candidates = generated[key] or {}
        table.sort(candidates, function(a, b)
            return a.item.name < b.item.name
        end)
        local repository = "TD" .. model.capitalize(entry.ctor) .. "Repository"
        out[repository .. ".h"] = header_text(m, entry, candidates)
        out[repository .. ".m"] = implementation_text(m, entry, candidates)
    end
    return out, generated
end

function read_routes(root)
    return parse_routes(io.readfile(path.join(root, ROUTE)))
end

function main(mode)
    if mode ~= "--check" then
        raise("usage: repository.lua --check")
    end
    local root = path.join(os.scriptdir(), "..", "..")
    local m = model.build(schema.parse(io.readfile(path.join(root, "tdlib", "td_api.tl"))))
    model.select_roots(m, {})
    local spec = repository_spec.spec()
    local _, generated = files(m, spec, read_routes(root))
    local total = 0
    for _, key in ipairs(sorted_keys(generated)) do
        total = total + #generated[key]
        print(string.format("feature-repository: %s generates %d patches", key, #generated[key]))
    end
    print(string.format("feature-repository: %d update patches consistent with %s and tools/tdlib/repository_spec.lua", total, ROUTE))
end

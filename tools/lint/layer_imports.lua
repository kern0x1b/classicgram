import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

-- The layers, bottom up: the data model and the wire types; the wire and the calls; the TDLib client, which
-- Stores and Services consume; the stores and services; the views and companions; the screens and the app.
-- The utilities, theme, layout, media and storage sit where their importers and imports put them.
local LAYER_RANK = {Model = 0, ["Wire/Types"] = 0, Wire = 1, Calls = 1, Utilities = 1, Theme = 1, Layout = 1,
    TDLibClient = 2, Stores = 3, Services = 3, Media = 3, Storage = 3, Views = 4, Companions = 4, App = 5}
local SCREENS_RANK = 5
local IMPORT = [==[#\s*import\s*"([^"]+)"]==]
local ERROR_CHECK = [==[static\s+BOOL\s+(TG\w*IsError)\s*\(]==]
local RULES = {"rank", "screen-wall", "tdlib-schema", "error-check", "update-routes"}
local BASELINE_FLAGS = {["--baseline-rank"] = "rank", ["--baseline-screen-wall"] = "screen-wall", ["--baseline-tdlib-schema"] = "tdlib-schema"}
local SCHEMA_MARKERS = {{'@"@type"', "names TDLib's own type discriminator"}, {"td_json_client", "reaches tdjson directly"},
    {"td_json", "reaches tdjson directly"}}
local SCHEMA_ALLOWED = {TDLibClient = true, Wire = true}

local function dirname(relpath)
    return relpath:match("^(.*)/[^/]*$") or ""
end

local function basename(relpath)
    return relpath:match("([^/]*)$")
end

-- The folders of build/generated and the layer each one belongs to: the generated TDLib types are the wire
-- layer, the generated sender extension is the TDLib client, the generated screens are screens.
local GENERATED_LAYER = {tdlib = "Wire", ["tdlib-senders"] = "TDLibClient", uigen_screens = "Screens",
    strings = "Model", localization = "Model"}
local GENERATED_PREFIX = "@generated"

local function package_for(relpath)
    local first, second = relpath:match("^([^/]+)/([^/]+)")
    if first == GENERATED_PREFIX then return GENERATED_LAYER[second] or relpath end
    if first == "Wire" and second == "Types" then return "Wire/Types" end
    if first == "Screens" then return second and "Screens/" .. second or "Screens" end
    return first or relpath
end

local function is_screen(package)
    return package == "Screens" or package:sub(1, 8) == "Screens/"
end

local function rank_for(package)
    return is_screen(package) and SCREENS_RANK or LAYER_RANK[package]
end

local function build_header_index(files)
    local index = {}
    for _, relpath in ipairs(files) do
        if relpath:sub(-2) == ".h" then
            local base = basename(relpath)
            index[base] = index[base] or {}
            table.insert(index[base], relpath)
        end
    end
    return index
end

local function resolve_import_targets(relpath, header_index)
    local targets = {}
    for _, line in ipairs(tree.split(tree.read(path.join(tree.src(), relpath)))) do
        local m = regex.search(IMPORT, line, "")
        if m then
            local imported = regex.group(m, 1)
            local candidates = header_index[basename(imported)] or {}
            local same_dir = {}
            for _, candidate in ipairs(candidates) do
                if dirname(candidate) == dirname(relpath) then same_dir[#same_dir + 1] = candidate end
            end
            for _, candidate in ipairs(#same_dir > 0 and same_dir or candidates) do
                targets[#targets + 1] = {imported, candidate}
            end
        end
    end
    return targets
end

local function per_file(files, check)
    local violations = {}
    for _, relpath in ipairs(files) do
        check(relpath, violations)
    end
    return violations
end

local function check_rank(files, header_index)
    return per_file(files, function(relpath, found)
        local importer = package_for(relpath)
        local importer_rank = rank_for(importer)
        if not importer_rank then return end
        for _, target in ipairs(resolve_import_targets(relpath, header_index)) do
            local imported_pkg = package_for(target[2])
            local imported_rank = imported_pkg ~= importer and rank_for(imported_pkg)
            if imported_rank and imported_rank > importer_rank then
                found[#found + 1] = {line = relpath .. " -> " .. target[1],
                    detail = string.format("%s [rank %d] imports %s [rank %d]", importer, importer_rank, imported_pkg, imported_rank)}
            end
        end
    end)
end

local function is_private_header(header)
    return basename(header):find("+", 1, true) ~= nil or basename(header):sub(-10) == "Internal.h"
end

local function check_screen_wall(files, header_index)
    return per_file(files, function(relpath, found)
        local importer = package_for(relpath)
        if not is_screen(importer) then return end
        for _, target in ipairs(resolve_import_targets(relpath, header_index)) do
            local imported_pkg = package_for(target[2])
            if is_screen(imported_pkg) and imported_pkg ~= importer and is_private_header(target[1]) then
                found[#found + 1] = {line = relpath .. " -> " .. target[1],
                    detail = string.format("%s reaches into %s's private header", importer, imported_pkg)}
            end
        end
    end)
end

local function check_error_checks(files)
    return per_file(files, function(relpath, found)
        if relpath:sub(-2) ~= ".m" and relpath:sub(-3) ~= ".mm" then return end
        for _, m in ipairs(regex.finditer(ERROR_CHECK, tree.read(path.join(tree.src(), relpath)), "")) do
            found[#found + 1] = {line = relpath .. " -> " .. regex.group(m, 1),
                detail = "declares its own copy of the TDLib error check instead of TGResultIsError"}
        end
    end)
end

local function check_tdlib_schema(files)
    return per_file(files, function(relpath, found)
        local package = package_for(relpath)
        if SCHEMA_ALLOWED[package] then return end
        local text = tree.read(path.join(tree.src(), relpath))
        for _, marker in ipairs(SCHEMA_MARKERS) do
            if tree.contains_text(text, marker[1]) then
                found[#found + 1] = {line = relpath .. " -> " .. marker[1], detail = package .. " " .. marker[2]}
                break
            end
        end
    end)
end

-- The update routes the generator writes. TGClient+UpdateHandling.m includes this file, so every class a route
-- messages is an edge of the TDLib client, whatever folder the generated file sits in.
local UPDATE_DISPATCH = "build/generated/tdlib/TGUpdateDispatch.inc"
local UPDATE_DISPATCH_IMPORTER = "TDLibClient"
local ROUTE_RECEIVER = "%[%s*(TG%u%w*)%s"

-- The routes in `text` that message a class whose header sits above `importer`'s layer.
local function route_violations(text, header_index, importer)
    local violations = {}
    local importer_rank = rank_for(importer)
    local seen = {}
    for class in text:gmatch(ROUTE_RECEIVER) do
        if not seen[class] then
            seen[class] = true
            for _, header in ipairs(header_index[class .. ".h"] or {}) do
                local imported_pkg = package_for(header)
                local imported_rank = imported_pkg ~= importer and rank_for(imported_pkg)
                if imported_rank and imported_rank > importer_rank then
                    violations[#violations + 1] = {line = UPDATE_DISPATCH .. " -> " .. header,
                        detail = string.format("%s [rank %d] routes to %s [rank %d]", importer, importer_rank, imported_pkg, imported_rank)}
                end
            end
        end
    end
    return violations
end

local function check_update_routes(files, header_index)
    local full = path.join(tree.root(), UPDATE_DISPATCH)
    if not os.isfile(full) then
        tree.die("layer-imports: " .. UPDATE_DISPATCH .. " is missing; build the project first")
    end
    return route_violations(io.readfile(full), header_index, UPDATE_DISPATCH_IMPORTER)
end

function self_test()
    local index = {
        ["TGCall.h"] = {"Services/TGCall.h"},
        ["TGStrings.h"] = {"Utilities/TGStrings.h"},
        ["TGClientCallUpdate.h"] = {"@generated/notifications/TGClientCallUpdate.h"},
    }
    local function expect(name, text, want)
        local got = #route_violations(text, index, UPDATE_DISPATCH_IMPORTER)
        if got ~= want then
            raise(string.format("layer-imports self-test: %s: want %d violation(s), got %d", name, want, got))
        end
    end
    expect("a route to a higher layer fails", "[[TGCall shared] handleUpdate:call];", 1)
    expect("a route to a lower layer passes", "[TGStrings foo];", 0)
    expect("a notification post is not a layer edge", "[TGClientCallUpdate postObject:self update:typed];", 0)
    expect("a message to self is not a class", "[self handleUpdate:typed];", 0)
end

local CHECKS = {
    rank = check_rank,
    ["update-routes"] = check_update_routes,
    ["screen-wall"] = check_screen_wall,
    ["tdlib-schema"] = check_tdlib_schema,
    ["error-check"] = check_error_checks,
}

local function parse_options(args)
    local options = {baselines = {}, rules = {}, structural = {}}
    local index = 1
    while index <= #args do
        local flag, value = args[index], args[index + 1]
        if BASELINE_FLAGS[flag] then
            options.baselines[BASELINE_FLAGS[flag]] = value
        elseif flag == "--rule" then
            if not table.contains(RULES, value) then
                tree.die("layer-imports: argument --rule: invalid choice: " .. tostring(value))
            end
            options.rules[#options.rules + 1] = value
        elseif flag == "--structural-package" then
            local rule, package = value:match("^([^:]*):?(.*)$")
            options.structural[rule] = options.structural[rule] or {}
            options.structural[rule][package] = true
        else
            tree.die("layer-imports: unrecognized arguments: " .. tostring(flag))
        end
        index = index + 2
    end
    if #options.rules == 0 then options.rules = RULES end
    return options
end

local function structural_count(violations, packages)
    local count = 0
    for _, violation in ipairs(violations) do
        if packages[package_for(violation.line:match("^(.-) %-> "))] then count = count + 1 end
    end
    return count
end

function main(args)
    local options = parse_options(args)
    local files = {}
    for _, file in ipairs(tree.walk(tree.src(), tree.all_sources(), {})) do
        files[#files + 1] = tree.relative(file):sub(#"src/" + 1)
    end
    -- Generated headers are import targets, not importers: they are indexed under their folder's layer.
    local generated_root = path.join(tree.root(), "build", "generated")
    local generated = {}
    if os.isdir(generated_root) then
        for _, file in ipairs(tree.walk(generated_root, {".h"}, {})) do
            generated[#generated + 1] = GENERATED_PREFIX .. "/" .. path.relative(file, generated_root)
        end
    end
    local header_index = build_header_index(table.join(files, generated))
    local total_new = 0
    for _, rule in ipairs(options.rules) do
        local violations = CHECKS[rule](files, header_index)
        local baseline = tree.baseline(options.baselines[rule])
        local new_count = 0
        for _, violation in ipairs(violations) do
            new_count = new_count + (baseline[violation.line] and 0 or 1)
        end
        local floor_note = ""
        local packages = options.structural[rule]
        if packages then
            local structural = structural_count(violations, packages)
            floor_note = string.format(", floor: %d structural (%s), %d convertible",
                structural, table.concat(tree.sorted(packages), "/"), #violations - structural)
        end
        print(string.format("[%s] violations found: %d (new: %d, baselined: %d%s)",
            rule, #violations, new_count, #violations - new_count, floor_note))
        for _, violation in ipairs(violations) do
            print(string.format("  %s  (%s)%s", violation.line, violation.detail, baseline[violation.line] and "" or "  [NEW]"))
        end
        print()
        total_new = total_new + new_count
    end
    return total_new > 0 and 1 or 0
end

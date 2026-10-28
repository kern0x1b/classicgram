import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local LAYER_RANK = {
    Model = 0,
    ["Wire/Types"] = 0,
    Wire = 2,
    Stores = 1,
    Layout = 1,
    Theme = 1,
    Utilities = 1,
    Views = 2,
    Media = 2,
    Storage = 2,
    Calls = 2,
    Services = 2,
    Companions = 2,
    App = 5,
}
local SCREENS_RANK = 5
local BOUNDARY_PACKAGE = "TDLibClient"
local IMPORT = [==[#\s*import\s*"([^"]+)"]==]
local RULES = {"rank", "screen-wall", "tdlib-schema", "error-check"}
local ERROR_CHECK = [==[static\s+BOOL\s+(TG\w*IsError)\s*\(]==]
local SCHEMA_MARKERS = {
    {'@"@type"', "names TDLib's own type discriminator"},
    {"td_json_client", "reaches tdjson directly"},
    {"td_json", "reaches tdjson directly"},
}
local SCHEMA_ALLOWED = {[BOUNDARY_PACKAGE] = true, Wire = true}

local function split_path(relpath)
    local parts = {}
    for part in relpath:gmatch("[^/]+") do
        parts[#parts + 1] = part
    end
    return parts
end

local function dirname(relpath)
    return relpath:match("^(.*)/[^/]*$") or ""
end

local function basename(relpath)
    return relpath:match("([^/]*)$")
end

local function package_for(relpath)
    local parts = split_path(relpath)
    if parts[1] == "Wire" and #parts >= 2 and parts[2] == "Types" then
        return "Wire/Types"
    end
    if parts[1] == "Screens" then
        if #parts >= 2 then
            return "Screens/" .. parts[2]
        end
        return "Screens"
    end
    return parts[1]
end

local function is_screen(package)
    return package == "Screens" or package:sub(1, 8) == "Screens/"
end

local function rank_for(package)
    if is_screen(package) then
        return SCREENS_RANK
    end
    return LAYER_RANK[package]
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

local function parse_imports(abspath)
    local imports = {}
    for _, line in ipairs(tree.split(tree.read(abspath))) do
        local m = regex.search(IMPORT, line, "")
        if m then
            imports[#imports + 1] = regex.group(m, 1)
        end
    end
    return imports
end

local function resolve_import_targets(relpath, header_index)
    local targets = {}
    local own_dir = dirname(relpath)
    for _, imported_header in ipairs(parse_imports(path.join(tree.src(), relpath))) do
        local candidates = header_index[basename(imported_header)] or {}
        local same_dir = {}
        for _, candidate in ipairs(candidates) do
            if dirname(candidate) == own_dir then
                same_dir[#same_dir + 1] = candidate
            end
        end
        for _, candidate in ipairs(#same_dir > 0 and same_dir or candidates) do
            targets[#targets + 1] = {imported_header, candidate}
        end
    end
    return targets
end

local function check_rank(files, header_index)
    local violations = {}
    for _, relpath in ipairs(files) do
        local importer = package_for(relpath)
        local importer_rank = rank_for(importer)
        if importer_rank then
            for _, target in ipairs(resolve_import_targets(relpath, header_index)) do
                local imported_pkg = package_for(target[2])
                local imported_rank = imported_pkg ~= importer and rank_for(imported_pkg)
                if imported_rank and imported_rank > importer_rank then
                    violations[#violations + 1] = {line = relpath .. " -> " .. target[1],
                        detail = string.format("%s [rank %d] imports %s [rank %d]", importer, importer_rank, imported_pkg, imported_rank)}
                end
            end
        end
    end
    return violations
end

local function is_private_header(header)
    local name = basename(header)
    return name:find("+", 1, true) ~= nil or name:sub(-10) == "Internal.h"
end

local function check_screen_wall(files, header_index)
    local violations = {}
    for _, relpath in ipairs(files) do
        local importer = package_for(relpath)
        if is_screen(importer) then
            for _, target in ipairs(resolve_import_targets(relpath, header_index)) do
                local imported_pkg = package_for(target[2])
                if is_screen(imported_pkg) and imported_pkg ~= importer and is_private_header(target[1]) then
                    violations[#violations + 1] = {line = relpath .. " -> " .. target[1],
                        detail = string.format("%s reaches into %s's private header", importer, imported_pkg)}
                end
            end
        end
    end
    return violations
end

local function check_private_error_checks(files)
    local violations = {}
    for _, relpath in ipairs(files) do
        if relpath:sub(-2) == ".m" or relpath:sub(-3) == ".mm" then
            local text = tree.read(path.join(tree.src(), relpath))
            for _, m in ipairs(regex.finditer(ERROR_CHECK, text, "")) do
                violations[#violations + 1] = {line = relpath .. " -> " .. regex.group(m, 1),
                    detail = "declares its own copy of the TDLib error check instead of TGResultIsError"}
            end
        end
    end
    return violations
end

local function check_tdlib_schema(files)
    local violations = {}
    for _, relpath in ipairs(files) do
        local package = package_for(relpath)
        if not SCHEMA_ALLOWED[package] then
            local text = tree.read(path.join(tree.src(), relpath))
            for _, marker in ipairs(SCHEMA_MARKERS) do
                if tree.contains_text(text, marker[1]) then
                    violations[#violations + 1] = {line = relpath .. " -> " .. marker[1],
                        detail = package .. " " .. marker[2]}
                    break
                end
            end
        end
    end
    return violations
end

local CHECKS = {
    rank = check_rank,
    ["screen-wall"] = check_screen_wall,
    ["tdlib-schema"] = check_tdlib_schema,
    ["error-check"] = check_private_error_checks,
}

local function parse_options(args)
    local options = {baselines = {}, rules = {}, structural = {}}
    local index = 1
    while index <= #args do
        local flag = args[index]
        local value = args[index + 1]
        if flag == "--baseline-rank" then
            options.baselines.rank = value
        elseif flag == "--baseline-screen-wall" then
            options.baselines["screen-wall"] = value
        elseif flag == "--baseline-tdlib-schema" then
            options.baselines["tdlib-schema"] = value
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
    if #options.rules == 0 then
        options.rules = RULES
    end
    return options
end

local function structural_count(violations, packages)
    local count = 0
    for _, violation in ipairs(violations) do
        if packages[package_for(violation.line:match("^(.-) %-> "))] then
            count = count + 1
        end
    end
    return count
end

function main(args)
    local options = parse_options(args)
    local files = {}
    for _, file in ipairs(tree.walk(tree.src(), tree.all_sources(), {})) do
        files[#files + 1] = tree.relative(file):sub(#"src/" + 1)
    end
    local header_index = build_header_index(files)
    local total_new = 0
    for _, rule in ipairs(options.rules) do
        local violations = CHECKS[rule](files, header_index)
        local baseline = tree.baseline(options.baselines[rule])
        local new_count = 0
        for _, violation in ipairs(violations) do
            if not baseline[violation.line] then
                new_count = new_count + 1
            end
        end
        local floor_note = ""
        local packages = options.structural[rule]
        if packages then
            local structural = structural_count(violations, packages)
            local names = {}
            for name in pairs(packages) do
                names[#names + 1] = name
            end
            table.sort(names)
            floor_note = string.format(", floor: %d structural (%s), %d convertible",
                structural, table.concat(names, "/"), #violations - structural)
        end
        print(string.format("[%s] violations found: %d (new: %d, baselined: %d%s)",
            rule, #violations, new_count, #violations - new_count, floor_note))
        for _, violation in ipairs(violations) do
            local marker = baseline[violation.line] and "" or "  [NEW]"
            print(string.format("  %s  (%s)%s", violation.line, violation.detail, marker))
        end
        print()
        total_new = total_new + new_count
    end
    return total_new > 0 and 1 or 0
end

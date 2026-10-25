import("schema", {rootdir = os.scriptdir()})

local function string_literals(root)
    local used = {}
    for _, file in ipairs(os.files(path.join(root, "src", "**.m"))) do
        for literal in io.readfile(file):gmatch('@"([%w_]+)"') do
            used[literal] = true
        end
    end
    for _, file in ipairs(os.files(path.join(root, "src", "**.mm"))) do
        for literal in io.readfile(file):gmatch('@"([%w_]+)"') do
            used[literal] = true
        end
    end
    return used
end

local function field_names(parsed)
    local names = {}
    for _, item in ipairs(parsed.constructors) do
        for _, field in ipairs(item.fields) do
            names[field.name] = true
        end
    end
    for _, item in ipairs(parsed.functions) do
        for _, field in ipairs(item.fields) do
            names[field.name] = true
        end
    end
    return names
end

local function partition(items, used, ambiguous)
    local covered, missing, unsure = {}, {}, {}
    for _, item in ipairs(items) do
        if used[item.name] then
            table.insert(covered, item)
        elseif ambiguous[item.name] then
            table.insert(unsure, item)
        else
            table.insert(missing, item)
        end
    end
    return covered, missing, unsure
end

local function percent(part, whole)
    if whole == 0 then
        return "n/a"
    end
    return string.format("%.1f%%", 100 * part / whole)
end

local function print_names(title, items)
    if #items == 0 then
        return
    end
    print(string.format("\n### %s (%d)\n", title, #items))
    for _, item in ipairs(items) do
        local summary = (item.description or ""):gsub("%s+", " ")
        if #summary > 110 then
            summary = summary:sub(1, 107) .. "..."
        end
        print(string.format("- `%s` %s", item.name, summary))
    end
end

function main(scheme_path, root)
    root = root or os.curdir()
    local parsed = schema.parse(io.readfile(scheme_path))
    local used = string_literals(root)
    local ambiguous = field_names(parsed)

    local updates = {}
    local bot_updates = 0
    for _, item in ipairs(parsed.constructors) do
        if item.result == "Update" then
            if (item.description or ""):lower():find("for bots only", 1, true) then
                bot_updates = bot_updates + 1
            else
                table.insert(updates, item)
            end
        end
    end

    local user_functions, bot_functions = {}, {}
    for _, item in ipairs(parsed.functions) do
        if schema.bot_only(item) then
            table.insert(bot_functions, item)
        else
            table.insert(user_functions, item)
        end
    end

    local update_covered, update_missing, update_unsure = partition(updates, used, ambiguous)
    local function_covered, function_missing, function_unsure = partition(user_functions, used, ambiguous)

    print("# TDLib coverage\n")
    print(string.format("Schema: %d constructors, %d functions; bot-only left out: %d functions, %d updates.", #parsed.constructors, #parsed.functions, #bot_functions, bot_updates))
    print("A name counts as covered when it appears as an Objective-C string literal in src.\n")
    print("| area | covered | total | share |")
    print("|---|---|---|---|")
    print(string.format("| updates | %d | %d | %s |", #update_covered, #updates, percent(#update_covered, #updates)))
    print(string.format("| functions (non-bot) | %d | %d | %s |", #function_covered, #user_functions, percent(#function_covered, #user_functions)))

    local class_names = {}
    for class_name, members in pairs(parsed.classes) do
        if #members >= 2 and class_name ~= "Update" then
            table.insert(class_names, class_name)
        end
    end
    table.sort(class_names)

    local class_rows = {}
    local class_missing = {}
    for _, class_name in ipairs(class_names) do
        local members = parsed.classes[class_name]
        local covered, missing, unsure = partition(members, used, ambiguous)
        local denominator = #members - #unsure
        if #missing > 0 then
            table.insert(class_rows, {name = class_name, covered = #covered, total = denominator, missing = missing})
        end
    end
    table.sort(class_rows, function(a, b)
        return #a.missing > #b.missing
    end)

    print_names("Updates not handled", update_missing)
    print(string.format("\nUpdates with names shared by a field, not judged: %d", #update_unsure))
    print_names("Functions never called", function_missing)
    print(string.format("\nFunctions with names shared by a field, not judged: %d", #function_unsure))

    print("\n### Variants never mentioned, by type with the most gaps\n")
    for index, row in ipairs(class_rows) do
        if index > 40 then
            break
        end
        local names = {}
        for _, item in ipairs(row.missing) do
            table.insert(names, "`" .. item.name .. "`")
        end
        print(string.format("- **%s** %d/%d covered; missing %s", row.name, row.covered, row.total, table.concat(names, ", ")))
    end
end

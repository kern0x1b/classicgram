import("library", {rootdir = path.join(os.scriptdir(), "..", "screens")})

local DROPPED = {id = true, title = true, component = true, kind = true}
local LITERAL = {copy = true, tone = true}
local SECTION_DROPPED = {id = true, rows = true, dynamic = true, component = true}

local function sorted(list)
    table.sort(list)
    return list
end

local function row_shape(row)
    local parts = {}
    for key, value in pairs(row) do
        if not DROPPED[key] and value ~= false then
            table.insert(parts, LITERAL[key] and (key .. "=" .. tostring(value)) or key)
        end
    end
    return row.kind .. "{" .. table.concat(sorted(parts), ",") .. "}"
end

local function section_shape(section)
    local parts = {}
    for key in pairs(section) do
        if not SECTION_DROPPED[key] then
            table.insert(parts, key)
        end
    end
    table.insert(parts, section.dynamic and "dynamic" or "rows")
    return "section{" .. table.concat(sorted(parts), ",") .. "}"
end

local function count_keys(set)
    local n = 0
    for _ in pairs(set) do
        n = n + 1
    end
    return n
end

local function record(members, shape, name, component)
    members[shape] = members[shape] or {screens = {}, raw = 0, component = 0}
    members[shape].screens[name] = true
    local field = component and "component" or "raw"
    members[shape][field] = members[shape][field] + 1
end

local function names_of(set)
    local names = {}
    for name in pairs(set) do
        table.insert(names, name)
    end
    return table.concat(sorted(names), ", ")
end

local function report_shapes(title, members, shapes)
    local candidates, inside, raw_inside = {}, 0, 0
    for shape, member in pairs(members) do
        if count_keys(member.screens) >= 3 then
            table.insert(candidates, shape)
            inside = inside + member.raw + member.component
            raw_inside = raw_inside + member.raw
        end
    end
    print(string.format("%s shapes %d, in 3+ screens %d covering %d, raw among them %d",
        title, shapes, #candidates, inside, raw_inside))
    for _, shape in ipairs(sorted(candidates)) do
        local member = members[shape]
        print(string.format("  %-40s screens %d raw %d component %d (%s)", shape, count_keys(member.screens),
            member.raw, member.component, names_of(member.screens)))
    end
    return raw_inside
end

function main(root)
    root = path.absolute(root or path.join(os.scriptdir(), "..", ".."))
    local lib = library.load_library(root)
    local raw_entries = library.screens(root)
    local copies = library.screens(root)
    local rows, sections = {}, {}
    local totals = {rows = 0, component_rows = 0, sections = 0, component_sections = 0}
    for index, entry in ipairs(raw_entries) do
        local expanded = library.expand(copies[index].description, lib, entry.name)
        for position, section in ipairs(expanded.sections) do
            local raw_section = entry.description.sections[position]
            local section_component = raw_section.component ~= nil
            totals.sections = totals.sections + 1
            if section_component then
                totals.component_sections = totals.component_sections + 1
            end
            record(sections, section_shape(section), entry.name, section_component)
            local raw_rows = raw_section.rows or {}
            for row_index, row in ipairs(section.rows or {}) do
                local raw_row = raw_rows[row_index]
                local component = raw_row ~= nil and raw_row.component ~= nil
                totals.rows = totals.rows + 1
                if component then
                    totals.component_rows = totals.component_rows + 1
                end
                record(rows, row_shape(row), entry.name, component)
            end
        end
    end
    print(string.format("screens %d, sections %d (component %d), rows %d (component %d)",
        #raw_entries, totals.sections, totals.component_sections, totals.rows, totals.component_rows))
    local shape_count = 0
    for _ in pairs(rows) do
        shape_count = shape_count + 1
    end
    local raw_rows_inside = report_shapes("row", rows, shape_count)
    shape_count = 0
    for _ in pairs(sections) do
        shape_count = shape_count + 1
    end
    local raw_sections_inside = report_shapes("section", sections, shape_count)
    print(string.format("promotion backlog: raw rows %d, raw sections %d", raw_rows_inside, raw_sections_inside))
end

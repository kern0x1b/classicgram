import("route_spec", {rootdir = os.scriptdir()})

local FILE = "TGUpdateDispatch.inc"
local SPEC = "tools/tdlib/route_spec.lua"

function rows_by_group(spec)
    local groups, rows = {}, {}
    for _, entry in ipairs(spec.groups) do
        groups[entry[1]] = true
    end
    for _, row in ipairs(spec.dispatch) do
        if not groups[row[1]] then
            raise(string.format("feature-dispatch: %s has a dispatch row but is not a group in %s", row[1], SPEC))
        end
        if rows[row[1]] then
            raise(string.format("feature-dispatch: %s has more than one dispatch row in %s", row[1], SPEC))
        end
        if row.body and #row > 1 then
            raise(string.format("feature-dispatch: %s names a body and also statements in %s", row[1], SPEC))
        end
        rows[row[1]] = row
    end
    for _, entry in ipairs(spec.groups) do
        if not rows[entry[1]] then
            raise(string.format("feature-dispatch: %s has no dispatch row in %s; add one, or a passive row {\"%s\"}", entry[1], SPEC, entry[1]))
        end
    end
    return rows
end

local function body_lines(row)
    if row.body then
        return {string.format("\t\t\t[self %s:obj typed:typed];", row.body)}
    end
    local lines = {}
    for i = 2, #row do
        table.insert(lines, "\t\t\t" .. row[i])
    end
    return lines
end

function files(spec)
    local rows = rows_by_group(spec)
    local lines = {
        "- (void)dispatchUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed group:(TGUpdateGroup)group {",
        "\tif (TGUpdateDispatchProbe)",
        "\t\tTGUpdateDispatchProbe(group);",
        "\tswitch (group) {",
    }
    for _, entry in ipairs(spec.groups) do
        table.insert(lines, "\t\tcase TGUpdateGroup" .. entry[1] .. ":")
        for _, line in ipairs(body_lines(rows[entry[1]])) do
            table.insert(lines, line)
        end
        table.insert(lines, "\t\t\treturn;")
    end
    table.insert(lines, "\t}")
    table.insert(lines, '\t[TGDecodeFault reportTypeName:@"TDUpdate" source:TGDecodeSourceUpdate reason:@"update group is not dispatched"];')
    table.insert(lines, "}")
    return {[FILE] = table.concat(lines, "\n") .. "\n"}
end

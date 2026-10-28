import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local INTERFACE = [==[^@(interface|protocol)\b]==]
local END_LINE = [==[^@end\b]==]
local DECLARATION = [==[^[-+]\s*\(]==]

local function blocks(lines)
    local spans, start = {}, nil
    for index, line in ipairs(lines) do
        if regex.match(INTERFACE, line, "") then
            start = index
        elseif regex.match(END_LINE, line, "") and start then
            spans[#spans + 1] = {start, index}
            start = nil
        end
    end
    return spans
end

local function declarations(lines, low, high)
    local found = {}
    local index = low
    while index < high do
        if regex.match(DECLARATION, lines[index], "") then
            local last = index
            while not tree.contains_text(lines[last], ";") and last + 1 < high do
                last = last + 1
            end
            local joined = table.concat(lines, " ", index, last)
            found[#found + 1] = {index, (joined:gsub("%s+", " "):match("^%s*(.-)%s*$"))}
            index = last
        end
        index = index + 1
    end
    return found
end

function main()
    local offenders = {}
    for _, header in ipairs(tree.walk(tree.src(), {".h"}, {})) do
        local lines = tree.split(tree.read(header))
        for _, span in ipairs(blocks(lines)) do
            local seen = {}
            for _, declaration in ipairs(declarations(lines, span[1], span[2])) do
                local line_number, text = declaration[1], declaration[2]
                if seen[text] then
                    offenders[#offenders + 1] = {header, seen[text], line_number, text}
                else
                    seen[text] = line_number
                end
            end
        end
    end
    if #offenders > 0 then
        for _, entry in ipairs(offenders) do
            print(string.format("[NEW] %s:%d repeats the declaration first made at line %d: %s",
                tree.relative(entry[1]), entry[3], entry[2], entry[4]))
        end
        print(string.format("lint-duplicate-declarations: %d duplicate declaration(s)", #offenders))
        return 1
    end
    print("lint-duplicate-declarations: no interface declares the same method twice")
    return 0
end

import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local TABLE_MIN_KINDS = 5
local CAPTION_RETURNED = [==[return[^;]*\bcaption\b[^;]*;]==]
local RAW_CAPTION = [==[content\[@"caption"\]]==]
local SHARED_TABLE = [==[TGMessage(Content)?KindLabel]==]
local ENDS_EMPTY = [==[return @"";\s*\}\s*$]==]
local DISAPPEARS = {"TGMediaContentDisappears", "TGMessageDisappears"}
local KIND = [==[isEqualToString:@"(message[A-Z]\w+)"]==]
local FUNCTION_START = [==[^[-+A-Za-z_].*\{\s*$]==]

local function count_of(text, character)
    local _, count = text:gsub("%" .. character, "")
    return count
end

local function functions(file)
    local lines = tree.split(tree.read(file))
    local found = {}
    local index = 1
    while index <= #lines do
        local line = lines[index]
        if regex.match(FUNCTION_START, line, "") and not tree.contains_text(line, "@interface") then
            local depth = count_of(line, "{") - count_of(line, "}")
            local last = index
            while depth > 0 and last + 1 <= #lines do
                last = last + 1
                depth = depth + count_of(lines[last], "{") - count_of(lines[last], "}")
            end
            found[#found + 1] = {index, table.concat(lines, "\n", index, last)}
            index = last
        end
        index = index + 1
    end
    return found
end

local function kinds_of(body)
    local seen, count = {}, 0
    for _, kind in ipairs(regex.findall(KIND, body, "")) do
        if not seen[kind] then
            seen[kind] = true
            count = count + 1
        end
    end
    return count
end

local function offenders(root)
    local found = {}
    for _, file in ipairs(tree.walk(root, nil, {})) do
        for _, fn in ipairs(functions(file)) do
            local line, body = fn[1], fn[2]
            if kinds_of(body) >= TABLE_MIN_KINDS and regex.search(CAPTION_RETURNED, body, "s")
                and regex.search(RAW_CAPTION, body, "") and not tree.contains_any(body, DISAPPEARS) then
                found[#found + 1] = {path = file, line = line, reason = "returns a caption without asking whether it disappears"}
            end
        end
        for _, fn in ipairs(functions(file)) do
            local line, body = fn[1], fn[2]
            if kinds_of(body) >= TABLE_MIN_KINDS and not regex.search(SHARED_TABLE, body, "")
                and regex.search(ENDS_EMPTY, body, "") then
                found[#found + 1] = {path = file, line = line,
                    reason = 'names message kinds and answers an empty string for the rest, which draws a row with nothing in it'}
            end
        end
    end
    return found
end

function main(args)
    return tree.report("lint-preview-tables", offenders(tree.root_argument(args)),
        "every preview that names message kinds falls through to the shared table and checks for disappearing media before it reads a caption",
        "%d preview(s) need attention")
end

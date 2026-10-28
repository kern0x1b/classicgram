import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local ALLOWED = {
    ["src/Utilities/TGDateUtils.mm"] = true,
    ["src/Utilities/TGLocalization.m"] = true,
}
local FORMATTER = [==[\[\[NSDateFormatter alloc\] init\]]==]
local SHOWS_DATE = [[(setDateFormat:|setDateStyle:|setTimeStyle:|\.dateFormat\s*=|\.dateStyle\s*=|\.timeStyle\s*=)]]
local LOCALE_ID = [[initWithLocaleIdentifier:@"(?!en_US_POSIX")]]

local function offenders(root)
    local found = {}
    for _, file in ipairs(tree.walk(root, nil, {})) do
        if not ALLOWED[file] then
            local lines = tree.split(tree.read(file))
            for index, line in ipairs(lines) do
                if regex.search(LOCALE_ID, line, "") then
                    found[#found + 1] = {path = file, line = index, reason = "spells out a locale identifier"}
                end
                if regex.search(FORMATTER, line, "") then
                    local window = table.concat(lines, "\n", index, math.min(index + 11, #lines))
                    if regex.search(SHOWS_DATE, window, "") then
                        found[#found + 1] = {path = file, line = index, reason = "formats a date without TGDateUtils"}
                    end
                end
            end
        end
    end
    return found
end

function main(args)
    return tree.report("lint-date-formatting", offenders(tree.root_argument(args)),
        "every visible date goes through TGDateUtils", "%d site(s) outside TGDateUtils")
end

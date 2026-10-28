import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local SCANNED = {"TDLibClient", "Wire"}
local ACCESSOR = [==[static\s+(?:int64_t|long long)\s+(\w+)\(id\s+\w+\)\s*\{(.*?)\n\}]==]

local function offenders()
    local found = {}
    for _, scanned in ipairs(SCANNED) do
        for _, file in ipairs(tree.walk(path.join(tree.src(), scanned), {".m"}, {})) do
            local text = tree.read(file)
            for _, m in ipairs(regex.finditer(ACCESSOR, text, "s")) do
                local body = regex.group(m, 2)
                if tree.contains_text(body, "NSNumber") and not tree.contains_any(body, {"NSString", "TGTDLibInt64"}) then
                    found[#found + 1] = {tree.relative(file), tree.line_at(text, m.start), regex.group(m, 1)}
                end
            end
        end
    end
    return found
end

function main()
    local found = offenders()
    for _, entry in ipairs(found) do
        print(string.format("%s:%d: %s reads an int64 as NSNumber only", entry[1], entry[2], entry[3]))
    end
    if #found > 0 then
        print("TDLib sends int64 fields as JSON strings and int53 fields as numbers, so an NSNumber-only reader silently returns 0 for every sticker set, gift, effect or custom emoji id; read them with TGTDLibInt64")
        return 1
    end
    print("lint-tdlib-int64-reads: every int64 reader accepts the string TDLib sends")
    return 0
end

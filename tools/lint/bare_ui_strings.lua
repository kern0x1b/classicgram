import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local SINKS = {[==[\.(?:text|title|placeholder|prompt)\s*=\s*]==], "setTitle:", "setText:", "setPlaceholder:",
    "initWithTitle:", "otherButtonTitles:", "cancelButtonTitle:", "destructiveButtonTitle:", "message:"}
local SINK_RE = "(?:" .. table.concat(SINKS, "|") .. [==[)@"((?:[^"\\]|\\.)*)"]==]

local function looks_like_prose(text)
    if not text:find("[A-Za-z][A-Za-z]") then return false end
    if text:match("^%s*(.-)%s*$"):find(" ", 1, true) then return true end
    return text:find("^[A-Z][a-z][a-z]+\n?$") ~= nil
end

function main()
    local count = 0
    for _, file in ipairs(tree.walk(tree.src())) do
        local text = tree.read(file)
        for _, m in ipairs(regex.finditer(SINK_RE, text, "")) do
            local literal = regex.group(m, 1)
            if looks_like_prose(literal) then
                count = count + 1
                print(string.format('[NEW] %s:%d "%s" reaches the screen as an English literal; wrap it in TGL with a Localizable.strings key',
                    tree.relative(file), tree.line_at(text, m.start), literal))
            end
        end
    end
    if count > 0 then
        print(string.format("lint-bare-ui-strings: %d unlocalized user-visible literal(s)", count))
        return 1
    end
    print("lint-bare-ui-strings: every literal handed to a title, label, alert or sheet goes through TGL")
    return 0
end

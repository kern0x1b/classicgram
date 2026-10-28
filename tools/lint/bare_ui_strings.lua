import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local SINKS = {
    [==[\.(?:text|title|placeholder|prompt)\s*=\s*]==],
    "setTitle:",
    "setText:",
    "setPlaceholder:",
    "initWithTitle:",
    "otherButtonTitles:",
    "cancelButtonTitle:",
    "destructiveButtonTitle:",
    "message:",
}
local SINK_RE = "(?:" .. table.concat(SINKS, "|") .. [==[)@"((?:[^"\\]|\\.)*)"]==]
local WORD_RE = "[A-Za-z]{2,}"
local TITLE_CASE = "^[A-Z][a-z]{2,}$"

local function looks_like_prose(text)
    if not regex.search(WORD_RE, text, "") then
        return false
    end
    if text:match("^%s*(.-)%s*$"):find(" ", 1, true) then
        return true
    end
    return regex.search(TITLE_CASE, text, "") ~= nil
end

function main(args)
    local bare = {}
    for _, file in ipairs(tree.walk(tree.src())) do
        local text = tree.read(file)
        local relative = tree.relative(file)
        for _, m in ipairs(regex.finditer(SINK_RE, text, "")) do
            local literal = regex.group(m, 1)
            if looks_like_prose(literal) then
                bare[#bare + 1] = {relative, tree.line_at(text, m.start), literal}
            end
        end
    end
    for _, entry in ipairs(bare) do
        print(string.format('[NEW] %s:%d "%s" reaches the screen as an English literal; wrap it in TGL with a Localizable.strings key',
            entry[1], entry[2], entry[3]))
    end
    if #bare > 0 then
        print(string.format("lint-bare-ui-strings: %d unlocalized user-visible literal(s)", #bare))
        return 1
    end
    print("lint-bare-ui-strings: every literal handed to a title, label, alert or sheet goes through TGL")
    return 0
end

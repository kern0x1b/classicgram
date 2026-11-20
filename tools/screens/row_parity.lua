local KINDS = {
    action = "actionRow", action_row = "actionRow",
    destructive = "destructiveRow", destructive_row = "destructiveRow",
    value = "valueRow", value_row = "valueRow",
    switch = "switchRow", switch_row = "switchRow",
    link = "linkRow", link_row = "linkRow",
    disclosure = "disclosureRow",
    text = "textRow",
}

local function tables_of(text)
    local found = {}
    local depth, start = 0, nil
    for index = 1, #text do
        local char = text:sub(index, index)
        if char == "{" then
            depth = depth + 1
            if depth == 1 then
                start = index
            elseif depth > 0 then
                start = start or index
            end
        elseif char == "}" then
            depth = depth - 1
        end
    end
    local position = 1
    while true do
        local open = text:find("{", position, true)
        if not open then
            break
        end
        local level, close = 0, nil
        for index = open, #text do
            local char = text:sub(index, index)
            if char == "{" then
                level = level + 1
            elseif char == "}" then
                level = level - 1
                if level == 0 then
                    close = index
                    break
                end
            end
        end
        if not close then
            break
        end
        found[#found + 1] = text:sub(open, close)
        position = open + 1
    end
    return found
end

local function old_rows(text)
    local rows = {}
    for _, body in ipairs(tables_of(text)) do
        local key = body:match("title = {key = \"([%w%._]+)\"")
        local word = body:match("kind = \"(%w+)\"") or body:match("component = \"([%w_]+)\"")
        local inner = body:sub(2)
        if key and word and KINDS[word] and not inner:find("{[^{}]*component = ", 1) then
            local flat = body:gsub("%s+", " ")
            if not (flat:match("^{ *id = \"[%w_]+\", *header") and not flat:find("rows = ", 1, true)) then
                rows[#rows + 1] = {
                    key = key,
                    ctor = KINDS[word],
                    copy = body:find("copy = true", 1, true) ~= nil,
                    tone = body:match("tone = \"(%w+)\""),
                    id = body:match("id = \"([%w_%.]+)\""),
                }
            end
        end
    end
    return rows
end

local TONES = {normal = "Normal", primary = "Primary", muted = "Muted", accent = "Accent", info = "Info", destructive = "Destructive", disabled = "Disabled"}

local function new_rows(text)
    local rows = {}
    for line in text:gmatch("[^\n]+") do
        local ctor = line:match("%[UGTableRow (%w+)Row%f[%u]") or line:match("%[UGTableRow (%w+)RowWithIdentifier")
        local key = line:match("title:UGStr_([%w_]+)%(")
        if ctor and key then
            rows[#rows + 1] = {
                key = key,
                ctor = ctor .. "Row",
                copy = line:find("copyable:YES", 1, true) ~= nil,
                tone = line:match("tone:UGTableRowTone(%w+)") or line:match("withTitleTone:UGTableRowTone(%w+)"),
                line = line,
            }
        end
    end
    return rows
end

function main(ref, ...)
    local root = os.curdir()
    local problems, checked = {}, 0
    for _, area_name in ipairs({...}) do
        local area, name = area_name:match("^(%w+)/([%w_]+)$")
        local class = "TG" .. name:gsub("^%l", string.upper):gsub("_(%l)", string.upper)
        local old_text = os.iorun("git", {"show", ref .. ":screens/" .. area .. "/" .. name .. ".lua"})
        local new_text = io.readfile(path.join(root, "tests", "uigen_golden", "expected", class .. "Controller.m"))
        local olds = old_rows(old_text)
        local news = new_rows(new_text)
        for _, old in ipairs(olds) do
            local flat_key = old.key:gsub("%.", "_")
            local match = nil
            for _, new in ipairs(news) do
                if new.key == flat_key then
                    match = new
                    break
                end
            end
            checked = checked + 1
            if not match then
                problems[#problems + 1] = area_name .. ": row '" .. old.key .. "' (" .. old.ctor .. ") is not in the generated screen"
            else
                if match.ctor ~= old.ctor then
                    problems[#problems + 1] = area_name .. ": row '" .. old.key .. "' was " .. old.ctor .. ", is " .. match.ctor
                end
                if match.copy ~= old.copy then
                    problems[#problems + 1] = area_name .. ": row '" .. old.key .. "' copy was " .. tostring(old.copy) .. ", is " .. tostring(match.copy)
                end
                local want = old.tone and TONES[old.tone] or nil
                if old.ctor == "linkRow" and not want then
                    want = "Accent"
                end
                if want and match.tone and match.tone ~= want then
                    problems[#problems + 1] = area_name .. ": row '" .. old.key .. "' tone was " .. want .. ", is " .. match.tone
                end
                if want and not match.tone and want ~= "Accent" and old.ctor == "linkRow" then
                    problems[#problems + 1] = area_name .. ": row '" .. old.key .. "' tone was " .. want .. ", generated row has none"
                end
            end
        end
    end
    for _, problem in ipairs(problems) do
        print(problem)
    end
    print("row parity: " .. checked .. " static row(s) compared, " .. #problems .. " difference(s)")
end

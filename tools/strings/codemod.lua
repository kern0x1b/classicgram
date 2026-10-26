local catalogue = import("catalogue", {rootdir = os.scriptdir()})
local strings_file = import("strings_file", {rootdir = os.scriptdir()})
local objc = import("objc_lexer", {rootdir = os.scriptdir()})

local ENGLISH = path.join("src", "Resources", "Localization", "en.lproj", "Localizable.strings")
local IMPORT = '#import "TGStrings.h"'
local LOCAL_IMPORT = '#import "TGLocalization.h"\n'
local FORMATTERS = {stringWithFormat = true, initWithFormat = true}
local APPENDERS = {appendFormat = "appendString", stringByAppendingFormat = "stringByAppendingString"}
local UNSUPPORTED_FORMATTERS = {localizedStringWithFormat = true}
local MAX_PASSES = 8
local EXTENSIONS = {"**.m", "**.mm", "**.h"}

local function show(text)
    local escaped = text:gsub("\n", "\\n")
    return (escaped:gsub("\t", "\\t"))
end

local function report(name, token, kind, detail, extra)
    local entry = {file = name, line = token.line, kind = kind, detail = detail}
    for field, value in pairs(extra or {}) do
        entry[field] = value
    end
    return entry
end

local function problem(name, token, kind, detail, extra)
    return nil, {report(name, token, kind, detail, extra)}
end

local function count_free(text)
    local masked = text:gsub("%%%%", "\1")
    masked = masked:gsub("%%[%-%+ #0']*%d*[hlLqjzt]*[diuoxX@]", "#")
    return (masked:gsub("\1", "%%%%"))
end

local function plural_same(code, table_text)
    return count_free(code) == count_free(table_text)
end

local function percent_same(code, table_text)
    return code == (table_text:gsub("%%%%", "%%"))
end

local function difference(name, token, key, code, table_text, same)
    local kind = (same and same(code, table_text)) and "equivalent" or "mismatch"
    return report(name, token, kind, key, {key = key, code = code, table = table_text})
end

local function literal_range(tokens, first, last)
    if first > last then
        return nil
    end
    local parts = {}
    for index = first, last do
        local kind = tokens[index].kind
        if kind ~= "string" and kind ~= "cstring" then
            return nil
        end
        parts[#parts + 1] = objc.value(tokens[index])
    end
    return table.concat(parts)
end

local function single_literal(tokens, range)
    if range[1] ~= range[2] or tokens[range[1]].kind ~= "string" then
        return nil
    end
    return objc.value(tokens[range[1]])
end

local function receiver_text(tokens, first, last)
    local names = {}
    for index = first, last do
        names[#names + 1] = tokens[index].text
    end
    return table.concat(names, " ")
end

local function enclosing_bracket(tokens, from)
    local depth = 0
    for index = from, 1, -1 do
        local token = tokens[index]
        if token.kind == "punct" then
            if token.text == ")" or token.text == "]" or token.text == "}" then
                depth = depth + 1
            elseif token.text == "(" or token.text == "{" then
                if depth == 0 then
                    return nil
                end
                depth = depth - 1
            elseif token.text == "[" then
                if depth == 0 then
                    return index
                end
                depth = depth - 1
            end
        end
    end
    return nil
end

local function formatter_before(tokens, index)
    local colon = tokens[index - 1]
    local selector = tokens[index - 2]
    if not colon or colon.kind ~= "punct" or colon.text ~= ":" then
        return nil
    end
    if not selector or selector.kind ~= "ident" then
        return nil
    end
    if FORMATTERS[selector.text] or APPENDERS[selector.text] or UNSUPPORTED_FORMATTERS[selector.text] then
        return selector.text
    end
    return nil
end

local function formatted_message(tokens, partner, index, close)
    local selector = formatter_before(tokens, index)
    if not selector then
        return false
    end
    local receiver_open = enclosing_bracket(tokens, index - 3)
    if not receiver_open or not partner[receiver_open] then
        return nil, nil, "unsupported", "formatted outside a message"
    end
    local message_close = partner[receiver_open]
    local receiver = receiver_text(tokens, receiver_open + 1, index - 3)
    local keyword = APPENDERS[selector]
    local supported = keyword or (FORMATTERS[selector] and (
        (selector == "stringWithFormat" and receiver == "NSString")
        or (selector == "initWithFormat" and receiver == "[ NSString alloc ]")))
    if not supported then
        return nil, nil, "unsupported", selector .. " on " .. receiver .. " is not rewritten"
    end
    local message = {first = receiver_open, last = message_close, selector = index - 2, keyword = keyword}
    if close + 1 == message_close then
        message.extra = {}
        return true, message
    end
    if tokens[close + 1].kind == "punct" and tokens[close + 1].text == "," then
        message.extra = objc.split_arguments(tokens, partner, close + 2, message_close - 1)
        return true, message
    end
    return nil, nil, "unparsed", "the formatted call does not end after its arguments"
end

local function text_of(text, tokens, range)
    return objc.source(text, tokens, range[1], range[2])
end

local function plural_site(text, tokens, partner, index, ranges, name, cat)
    local token = tokens[index]
    local close = partner[index + 1]
    local key = single_literal(tokens, ranges[1])
    local info = cat.by_key[key]
    if info.kind ~= "plural" then
        return problem(name, token, "not-plural", key .. " is not a plural family", {key = key})
    end
    local one = literal_range(tokens, ranges[3][1], ranges[3][2])
    local other = literal_range(tokens, ranges[4][1], ranges[4][2])
    if not one or not other then
        return problem(name, token, "unparsed", "a plural form is not a string literal", {key = key})
    end
    if ranges[2][1] > ranges[2][2] then
        return problem(name, token, "unparsed", "the count is missing", {key = key})
    end
    local reports = {}
    local table_one, table_other = cat.values[key .. "_1"], cat.values[key .. "_any"]
    if one ~= table_one then
        reports[#reports + 1] = difference(name, token, key .. "_1", one, table_one, plural_same)
    end
    if other ~= table_other then
        reports[#reports + 1] = difference(name, token, key .. "_any", other, table_other, plural_same)
    end
    local edit = {s = token.s, e = tokens[close].e,
        text = info.name .. "(" .. text_of(text, tokens, ranges[2]) .. ")"}
    return edit, reports
end

local function text_site(text, tokens, partner, index, ranges, name, cat)
    local token = tokens[index]
    local close = partner[index + 1]
    local key = single_literal(tokens, ranges[1])
    local info = cat.by_key[key]
    if info.kind == "plural" or info.kind == "member" then
        return problem(name, token, "plural-plain", key .. " is a plural family; use TGLPlural", {key = key})
    end
    local english = literal_range(tokens, ranges[2][1], ranges[2][2])
    if not english then
        return problem(name, token, "unparsed", "the English text is not a string literal", {key = key})
    end
    local reports = {}
    if english ~= cat.values[key] then
        local same = info.kind == "format" and #info.types == 0 and percent_same or nil
        reports[#reports + 1] = difference(name, token, key, english, cat.values[key], same)
    end
    local formatted, message, problem_kind, problem_detail = formatted_message(tokens, partner, index, close)
    if problem_kind then
        reports[#reports + 1] = report(name, token, problem_kind, problem_detail, {key = key})
        return nil, reports
    end
    local wanted = #info.types
    if formatted then
        local arguments = {}
        for position, range in ipairs(message.extra) do
            if range[1] > range[2] then
                reports[#reports + 1] = report(name, token, "unparsed", "an argument is empty", {key = key})
                return nil, reports
            end
            arguments[position] = text_of(text, tokens, range)
        end
        if #arguments ~= wanted then
            reports[#reports + 1] = report(name, token, "arity", string.format(
                "%s takes %d argument(s), the call passes %d", key, wanted, #arguments), {key = key})
            return nil, reports
        end
        local accessor = info.name .. "(" .. table.concat(arguments, ", ") .. ")"
        if message.keyword then
            return {s = tokens[message.selector].s, e = tokens[message.last - 1].e,
                text = message.keyword .. ":" .. accessor}, reports
        end
        return {s = tokens[message.first].s, e = tokens[message.last].e, text = accessor}, reports
    end
    if wanted > 0 then
        reports[#reports + 1] = report(name, token, "unformatted", string.format(
            "%s is a format and is used as one; its raw text is read", key), {key = key})
        return {s = token.s, e = tokens[close].e, text = info.format_name .. "()"}, reports
    end
    if info.kind == "format" then
        reports[#reports + 1] = report(name, token, "percent", key
            .. " is written as a format; its accessor writes the percent sign", {key = key})
    end
    return {s = token.s, e = tokens[close].e, text = info.name .. "()"}, reports
end

local function site_edit(text, tokens, partner, index, name, cat)
    local token = tokens[index]
    local open = index + 1
    local close = partner[open]
    local macro = token.text
    local wanted = macro == "TGLPlural" and 4 or 2
    local ranges = objc.split_arguments(tokens, partner, open + 1, close - 1)
    if #ranges ~= wanted then
        return problem(name, token, "unparsed", string.format("%s takes %d arguments", macro, wanted))
    end
    local key = single_literal(tokens, ranges[1])
    if not key then
        return problem(name, token, "unparsed", "the key is not one string literal: "
            .. text_of(text, tokens, ranges[1]))
    end
    if not cat.by_key[key] then
        return problem(name, token, "missing-key", key, {key = key})
    end
    if macro == "TGLPlural" then
        if formatter_before(tokens, index) then
            return problem(name, token, "plural-formatted", key .. " already carries its count", {key = key})
        end
        return plural_site(text, tokens, partner, index, ranges, name, cat)
    end
    return text_site(text, tokens, partner, index, ranges, name, cat)
end

function scan(text, name, cat)
    local tokens = objc.lex(text, name)
    local partner = objc.match_brackets(tokens, name)
    local edits, reports = {}, {}
    for index, token in ipairs(tokens) do
        local following = tokens[index + 1]
        if token.kind == "ident" and (token.text == "TGL" or token.text == "TGLPlural")
            and following and following.kind == "punct" and following.text == "(" then
            local edit, found = site_edit(text, tokens, partner, index, name, cat)
            if edit then
                edits[#edits + 1] = edit
            end
            for _, entry in ipairs(found or {}) do
                reports[#reports + 1] = entry
            end
        end
    end
    return edits, reports
end

local function outermost(edits)
    local kept = {}
    for _, edit in ipairs(edits) do
        local nested = false
        for _, other in ipairs(edits) do
            if other ~= edit and other.s <= edit.s and edit.e <= other.e then
                nested = true
                break
            end
        end
        if not nested then
            kept[#kept + 1] = edit
        end
    end
    return kept
end

local function apply(text, edits)
    table.sort(edits, function (a, b) return a.s > b.s end)
    local result = text
    for _, edit in ipairs(edits) do
        result = result:sub(1, edit.s - 1) .. edit.text .. result:sub(edit.e + 1)
    end
    return result
end

local function with_import(text)
    if not text:find("TGStr_", 1, true) or text:find(IMPORT, 1, true) then
        return text
    end
    local _, finish = text:find(LOCAL_IMPORT, 1, true)
    if finish then
        return text:sub(1, finish) .. IMPORT .. "\n" .. text:sub(finish + 1)
    end
    local first = text:find("#import", 1, true)
    if first then
        return text:sub(1, first - 1) .. IMPORT .. "\n" .. text:sub(first)
    end
    return IMPORT .. "\n" .. text
end

function rewrite(text, name, cat, apply_edits)
    local reports, seen = {}, {}
    local function note(entries)
        for _, entry in ipairs(entries) do
            local identity = string.format("%d:%s:%s:%s", entry.line, entry.kind, entry.key or "", entry.detail or "")
            if not seen[identity] then
                seen[identity] = true
                reports[#reports + 1] = entry
            end
        end
    end
    local current, rewritten = text, 0
    for _ = 1, MAX_PASSES do
        local edits, found = scan(current, name, cat)
        note(found)
        local kept = outermost(edits)
        if #kept == 0 then
            break
        end
        rewritten = rewritten + #kept
        if not apply_edits then
            break
        end
        current = apply(current, kept)
    end
    if apply_edits then
        current = with_import(current)
    end
    return current, reports, rewritten
end

local function relative(root, file)
    return file:sub(#root + 2)
end

function table_for(root)
    local parsed = strings_file.parse(strings_file.read(path.join(root, ENGLISH)), ENGLISH)
    local cat = catalogue.build(parsed)
    if #cat.problems > 0 then
        raise("%s", "the English table has problems:\n  " .. table.concat(cat.problems, "\n  "))
    end
    return cat
end

function run(root, targets, apply_edits)
    local cat = table_for(root)
    local files, sites, by_kind, lines = 0, 0, {}, {}
    for _, target in ipairs(targets) do
        for _, extension in ipairs(EXTENSIONS) do
            for _, file in ipairs(os.files(path.join(target, extension))) do
                local text = strings_file.read(file)
                if text:find("TGL", 1, true) then
                    local name = relative(root, file)
                    local rewritten_text, reports, rewritten = text, {}, 0
                    try {
                        function ()
                            rewritten_text, reports, rewritten = rewrite(text, name, cat, apply_edits)
                        end,
                        catch {
                            function (message)
                                rewritten_text = text
                                reports = {{file = name, line = 1, kind = "unparsed-file", detail = tostring(message)}}
                            end
                        }
                    }
                    files = files + 1
                    sites = sites + rewritten
                    if apply_edits and rewritten_text ~= text then
                        io.writefile(file, rewritten_text)
                    end
                    for _, entry in ipairs(reports) do
                        by_kind[entry.kind] = (by_kind[entry.kind] or 0) + 1
                        if entry.kind == "mismatch" or entry.kind == "equivalent" then
                            lines[#lines + 1] = string.format("%s:%d %s %s\n    code : %s\n    table: %s",
                                entry.file, entry.line, entry.kind, entry.key, show(entry.code), show(entry.table or ""))
                        else
                            lines[#lines + 1] = string.format("%s:%d %s: %s",
                                entry.file, entry.line, entry.kind, entry.detail)
                        end
                    end
                end
            end
        end
    end
    table.sort(lines)
    for _, line in ipairs(lines) do
        io.write(line, "\n")
    end
    local kinds = {}
    for kind, count in pairs(by_kind) do
        kinds[#kinds + 1] = string.format("%s %d", kind, count)
    end
    table.sort(kinds)
    print(string.format("codemod: %d file(s) with TGL, %d site(s) %s%s",
        files, sites, apply_edits and "rewritten" or "rewritable",
        #kinds > 0 and ("; reports: " .. table.concat(kinds, ", ")) or ""))
    return {files = files, sites = sites, by_kind = by_kind}
end

function main(...)
    local apply_edits = false
    local targets = {}
    for _, argument in ipairs({...}) do
        if argument == "--write" then
            apply_edits = true
        elseif argument ~= "--check" then
            targets[#targets + 1] = argument
        end
    end
    local root = path.absolute(path.join(os.scriptdir(), "..", ".."))
    if #targets == 0 then
        targets = {path.join(root, "src")}
    end
    for index, target in ipairs(targets) do
        targets[index] = path.absolute(target, root)
    end
    local result = run(root, targets, apply_edits)
    local unresolved = 0
    for kind, count in pairs(result.by_kind) do
        if kind ~= "mismatch" and kind ~= "equivalent" and kind ~= "percent" and kind ~= "unformatted" then
            unresolved = unresolved + count
        end
    end
    if unresolved > 0 or (not apply_edits and (result.by_kind.mismatch or 0) > 0) then
        raise("%s", "codemod: sites are left for hand work or differ from the table; see the reports above")
    end
    return result
end

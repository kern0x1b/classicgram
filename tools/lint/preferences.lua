import("tree", {rootdir = os.scriptdir()})
import("spec", {rootdir = path.join(os.scriptdir(), "..", "preferences")})

local SPEC = spec
local DEFINITION = [==[NSString%s*%*const%s+([%w_]+)%s*=%s*@"([^"]*)"]==]

local function defaults_line(line)
    return line:find("efaults", 1, true) ~= nil
end

local function literal_keys(line)
    local keys = {}
    for key in line:gmatch('[Ff]orKey:%s*@"([^"]*)"') do keys[#keys + 1] = key end
    for key in line:gmatch('defaultsKey:%s*@"([^"]*)"') do keys[#keys + 1] = key end
    return keys
end

local function add(found, rule, rel, number, reason)
    found[#found + 1] = {rule = rule, path = rel, line = number, reason = reason}
end

local function gating(entries, allowed, found)
    for _, entry in ipairs(entries) do
        if not allowed[entry.rel] then
            for number, line in ipairs(tree.split(entry.text)) do
                if line:find("NSUserDefaults", 1, true) then
                    add(found, "gating", entry.rel, number, "NSUserDefaults outside the generated layer: declare the key in tools/preferences/spec.lua or list this file in an exception")
                    break
                end
            end
        end
    end
end

local function literal_defaults_keys(entries, spec_keys, exception_keys, found)
    for _, entry in ipairs(entries) do
        local lines = tree.split(entry.text)
        for number, line in ipairs(lines) do
            if defaults_line(line) or (number > 1 and defaults_line(lines[number - 1])) then
                for _, key in ipairs(literal_keys(line)) do
                    if not spec_keys[key] and not exception_keys[key] then
                        add(found, "literal-key", entry.rel, number, "literal defaults key " .. key .. " is neither in the spec nor an exception")
                    end
                end
            end
        end
    end
end

local function spec_literals(entries, spec_keys, found)
    for _, entry in ipairs(entries) do
        local hit = false
        for key in pairs(spec_keys) do
            if entry.text:find('@"' .. key .. '"', 1, true) then hit = true; break end
        end
        if hit then
            for number, line in ipairs(tree.split(entry.text)) do
                for key in pairs(spec_keys) do
                    if line:find('@"' .. key .. '"', 1, true) then
                        add(found, "spec-literal", entry.rel, number, "spec key " .. key .. " is read through TGPreferences: use the generated accessor, not the literal")
                    end
                end
            end
        end
    end
end

local function duplicate_keys(entries, found)
    local declared, names = {}, {}
    for _, entry in ipairs(entries) do
        for number, line in ipairs(tree.split(entry.text)) do
            for name, literal in line:gmatch(DEFINITION) do
                declared[#declared + 1] = {name = name, literal = literal, rel = entry.rel, line = number}
                names[name] = true
            end
        end
    end
    local used = {}
    for _, entry in ipairs(entries) do
        for _, line in ipairs(tree.split(entry.text)) do
            if defaults_line(line) then
                for ident in line:gmatch("[%a_][%w_]*") do
                    if names[ident] then used[ident] = true end
                end
            end
        end
    end
    local by_literal = {}
    for _, item in ipairs(declared) do
        if used[item.name] then
            by_literal[item.literal] = by_literal[item.literal] or {}
            table.insert(by_literal[item.literal], item)
        end
    end
    for literal, items in pairs(by_literal) do
        if #items > 1 then
            for _, item in ipairs(items) do
                add(found, "duplicate-key", item.rel, item.line, "defaults key " .. literal .. " is declared more than once; keep one constant")
            end
        end
    end
end

local function stale_exceptions(entries, exceptions, found)
    local texts = {}
    for _, entry in ipairs(entries) do texts[entry.rel] = entry.text end
    for _, entry in ipairs(exceptions) do
        local any = false
        for _, file in ipairs(entry.files) do
            local text = texts[file]
            if text and text:find(entry.key, 1, true) then any = true end
        end
        if not any then
            add(found, "stale-exception", entry.files[1], 1, "exception " .. entry.key .. " is no longer read in any listed file")
        end
        for _, file in ipairs(entry.files) do
            local text = texts[file]
            if text and not text:find(entry.key, 1, true) and not text:find("NSUserDefaults", 1, true) then
                add(found, "stale-exception", file, 1, "exception file no longer reads " .. entry.key .. " or NSUserDefaults")
            end
        end
    end
end

local function lint(entries, spec, exceptions)
    local spec_keys, exception_keys, allowed = {}, {}, {}
    for _, entry in ipairs(spec.keys) do spec_keys[entry.key] = entry.name end
    for _, entry in ipairs(exceptions) do
        exception_keys[entry.key] = true
        for _, file in ipairs(entry.files) do allowed[file] = true end
    end
    local found = {}
    gating(entries, allowed, found)
    literal_defaults_keys(entries, spec_keys, exception_keys, found)
    spec_literals(entries, spec_keys, found)
    duplicate_keys(entries, found)
    stale_exceptions(entries, exceptions, found)
    return found
end

function main(args)
    local spec = SPEC.preferences()
    local exceptions = SPEC.exceptions()
    local entries = {}
    for _, file in ipairs(tree.texts(tree.src(), tree.implementation_and_headers())) do
        entries[#entries + 1] = {rel = tree.relative(file.path), text = file.text}
    end
    local found = lint(entries, spec, exceptions)
    return tree.report("lint-preferences", found,
        string.format("%d spec keys and %d exceptions agree with every NSUserDefaults use in src", #spec.keys, #exceptions),
        "%d preference finding(s)")
end

local function count(found, rule)
    local total = 0
    for _, item in ipairs(found) do
        if item.rule == rule then total = total + 1 end
    end
    return total
end

function self_test()
    local spec = {class = "TGPreferencesFixture", keys = {{name = "known", key = "KnownName", type = "bool", default = false}}}
    local owner = {key = "Excepted", files = {"src/Fixture/Owner.m"}, reason = "fixture"}
    local gone = {key = "Gone", files = {"src/Fixture/Gone.m"}, reason = "fixture"}

    local clean = lint({{rel = "src/Fixture/Owner.m", text = '[[NSUserDefaults standardUserDefaults] boolForKey:@"Excepted"];'}}, spec, {owner})
    tree.ensure(#clean == 0, "a listed file reading its own exception is clean")

    local gated = lint({
        {rel = "src/Fixture/Owner.m", text = '[[NSUserDefaults standardUserDefaults] boolForKey:@"Excepted"];'},
        {rel = "src/Fixture/Plain.m", text = '[[NSUserDefaults standardUserDefaults] boolForKey:@"Excepted"];'},
    }, spec, {owner})
    tree.ensure(count(gated, "gating") == 1, "NSUserDefaults in an unlisted file is a gating finding")

    local literal = lint({{rel = "src/Fixture/Owner.m", text = '[defaults setBool:YES forKey:@"Unknown"];\n[defaults synchronize];'}}, spec, {owner})
    tree.ensure(count(literal, "literal-key") == 1, "a literal defaults key outside spec and exceptions is a finding")

    local multiline = lint({{rel = "src/Fixture/Owner.m", text = '[defaults setBool:YES\n\t\t\t\t\t forKey:@"Unknown"];'}}, spec, {owner})
    tree.ensure(count(multiline, "literal-key") == 1, "a forKey literal on the line after the defaults call is caught")

    local spec_literal = lint({{rel = "src/Fixture/Owner.m", text = 'NSString *name = @"KnownName";\n[defaults boolForKey:@"Excepted"];'}}, spec, {owner})
    tree.ensure(count(spec_literal, "spec-literal") == 1, "a spec key literal outside generated code is a finding")

    local duplicate = lint({
        {rel = "src/Fixture/Dup1.m", text = 'NSString *const DupA = @"Shared";\n[defaults boolForKey:DupA];'},
        {rel = "src/Fixture/Dup2.m", text = 'static NSString *const DupB = @"Shared";\n[defaults boolForKey:DupB];'},
    }, spec, {owner})
    tree.ensure(count(duplicate, "duplicate-key") == 2, "two constants for one defaults key are both findings")

    local stale = lint({{rel = "src/Fixture/Gone.m", text = "nothing to see"}}, spec, {gone})
    tree.ensure(count(stale, "stale-exception") == 2, "an exception that no listed file reads is stale, with its file")
end

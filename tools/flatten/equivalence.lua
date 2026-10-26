local SEED = 20261025
local MUTANTS = 1000
local VARIANTS = 3
local MAX_DEPTH = 4
local PROBES = 41
local CHATS = {2001, 3001, 4001}
local ARRAY_TAG = "\0array"
local CLOCK_KEYS = {self_destruct_in = true, expires_in = true}
local STRINGS = {
    text = "Sample text", title = "Title", emoji = "\u{1F642}", file_name = "file.pdf",
    mime_type = "application/pdf", name = "Name", first_name = "Ann", last_name = "Lee",
    phone_number = "+100000", question = "Which?", option = "Yes", url = "https://example.com",
}
local PRIMITIVES = {
    int32 = "int", int53 = "int", int64 = "int", double = "float", string = "string",
    bytes = "bytes",
}
local NULL = {}
local FLAVOURS = {"", "x\u{0}y", "\u{e9}", "\u{1F642}", string.rep("a", 200), "messageText", "messagePhoto", "MESSAGETEXT"}
local ROOTS = {"message", "story", "formattedText", "forumTopic", "directMessagesChatTopic", "notification", "chatInviteLink"}

local function array(items)
    local value = items or {}
    value[ARRAY_TAG] = true
    return value
end

local function is_array(value)
    return value[ARRAY_TAG] == true
end

local function sorted_keys(container)
    local keys = {}
    for key in pairs(container) do
        if key ~= ARRAY_TAG then
            table.insert(keys, key)
        end
    end
    table.sort(keys, function (a, b)
        return tostring(a) < tostring(b)
    end)
    return keys
end

local function json_string(text)
    local escaped = text:gsub('[\0-\31"\\]', function (c)
        if c == '"' then return '\\"' end
        if c == "\\" then return "\\\\" end
        return string.format("\\u%04x", c:byte())
    end)
    return '"' .. escaped .. '"'
end

local function encode(value)
    if value == NULL then
        return "null"
    end
    local kind = type(value)
    if kind == "string" then
        return json_string(value)
    elseif kind == "boolean" then
        return tostring(value)
    elseif kind == "number" then
        if math.type(value) == "integer" then
            return string.format("%d", value)
        end
        return string.format("%.17g", value)
    end
    local parts = {}
    if is_array(value) then
        for _, item in ipairs(value) do
            table.insert(parts, encode(item))
        end
        return "[" .. table.concat(parts, ",") .. "]"
    end
    for _, key in ipairs(sorted_keys(value)) do
        table.insert(parts, json_string(key) .. ":" .. encode(value[key]))
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

local function clone(value)
    if type(value) ~= "table" or value == NULL then
        return value
    end
    local copy = {}
    for key, item in pairs(value) do
        copy[key] = clone(item)
    end
    return copy
end

local function read_schema(text)
    local constructors, results = {}, {}
    for line in text:gmatch("[^\n]+") do
        if line:match("^%-%-%-functions%-%-%-") then
            break
        end
        if not line:match("^//") and not line:match("^vector {") then
            local body, result = line:match("^(.-)%s*=%s*([%w_]+);%s*$")
            if body then
                local name, rest = body:match("^(%S+)%s*(.-)%s*$")
                local fields = {}
                for token in rest:gmatch("%S+") do
                    local field, typ = token:match("^([%w_]+):(.+)$")
                    if field then
                        table.insert(fields, {name = field, type = typ})
                    end
                end
                constructors[name] = {fields = fields, result = result}
                results[result] = results[result] or {}
                table.insert(results[result], name)
            end
        end
    end
    for _, list in pairs(results) do
        table.sort(list)
    end
    return constructors, results
end

local function primitive(kind, field, variant)
    if CLOCK_KEYS[field] then
        return 0
    end
    if kind == "int" then
        if field == "chat_id" then
            return CHATS[variant % #CHATS + 1]
        end
        if field == "user_id" or field == "sender_user_id" then
            return 1001 + variant % 2
        end
        return 3 + variant
    elseif kind == "float" then
        return 1.5 + variant
    elseif kind == "string" then
        return STRINGS[field] or ("sample" .. variant)
    end
    return "AQID"
end

local function generator(constructors, results)
    local generate_type

    local function generate_constructor(name, variant, depth, forced)
        local value = {["@type"] = name}
        for _, field in ipairs(constructors[name].fields) do
            local generated = generate_type(field.type, field.name, variant, depth + 1, forced)
            if generated ~= nil then
                value[field.name] = generated
            end
        end
        return value
    end

    function generate_type(typ, field, variant, depth, forced)
        if depth > MAX_DEPTH then
            return nil
        end
        local inner = typ:match("^vector<(.+)>$")
        if inner then
            if variant % 3 == 0 then
                return array()
            end
            local item = generate_type(inner, field, variant, depth + 1, forced)
            if item == nil then
                return array()
            end
            return array({item})
        end
        if typ == "Bool" then
            return variant % 2 == 0
        end
        if PRIMITIVES[typ] then
            return primitive(PRIMITIVES[typ], field, variant)
        end
        if results[typ] and forced and forced[typ] then
            return generate_constructor(forced[typ], variant, depth, forced)
        end
        if results[typ] then
            local list = results[typ]
            return generate_constructor(list[(variant + depth) % #list + 1], variant, depth, forced)
        end
        if constructors[typ] then
            return generate_constructor(typ, variant, depth, forced)
        end
        return nil
    end

    local function build_message(name, variant, forced)
        local message = generate_constructor("message", variant, 0, forced)
        message.content = generate_constructor(name, variant, 1, forced)
        return message
    end

    local function build_object(name, variant)
        return generate_constructor(name, variant, 0, nil)
    end

    return build_message, build_object
end

local function retype(value, replacement)
    if type(value) ~= "table" or value == NULL then
        return
    end
    for key, child in pairs(value) do
        if key == "@type" and type(child) == "string" then
            value[key] = replacement
        elseif type(child) == "table" then
            retype(child, replacement)
        end
    end
end

local function pick_site(root)
    local sites = {}
    local function walk(container)
        for _, key in ipairs(sorted_keys(container)) do
            table.insert(sites, {container, key})
            local value = container[key]
            if type(value) == "table" and value ~= NULL then
                walk(value)
            end
        end
    end
    walk(root)
    return sites[math.random(#sites)]
end

local function mutate(root, names, allTypes)
    local site = pick_site(root)
    if not site then return end
    local container, key = site[1], site[2]
    local value = container[key]
    local choice = math.random(7)
    if choice == 1 then
        container[key] = nil
    elseif choice == 2 then
        if key ~= "@type" then
            container[key] = NULL
        end
    elseif choice == 3 and math.type(value) == "integer" then
        local numbers = {0, -1, 1, 2147483647, 9007199254740993, 4294967296, 17}
        container[key] = numbers[math.random(#numbers)]
    elseif choice == 3 and math.type(value) == "float" then
        container[key] = 2.5
    elseif choice == 4 and type(value) == "string" then
        if key == "@type" then
            local pool = {names[math.random(#names)], allTypes[math.random(#allTypes)], "messageText\u{0}junk"}
            container[key] = pool[math.random(#pool)]
        else
            container[key] = FLAVOURS[math.random(#FLAVOURS)]
        end
    elseif choice == 5 and type(value) == "boolean" then
        container[key] = not value
    elseif choice == 6 and type(value) == "table" and is_array(value) then
        if #value > 0 then
            container[key] = array({value[1], value[1]})
        else
            container[key] = array()
        end
    elseif choice == 7 and type(value) == "table" and value ~= NULL and not is_array(value)
        and type(value["@type"]) == "string" then
        value["@type"] = allTypes[math.random(#allTypes)]
    end
    if CLOCK_KEYS[key] then
        container[key] = 0
    end
end

local function flatten_types(root)
    local found, seen = {}, {}
    for _, file in ipairs(os.files(path.join(root, "src", "Wire", "Flatten", "*.m"))) do
        for name in io.readfile(file):gmatch("TD(%u[%w]*)KindForTypeName") do
            if not seen[name] then
                seen[name] = true
                table.insert(found, name)
            end
        end
    end
    table.sort(found)
    return found
end

local function generate_inputs(root, schemaText)
    local constructors, results = read_schema(schemaText)
    local build_message, build_object = generator(constructors, results)
    local names = {}
    for _, name in ipairs(results.MessageContent) do
        table.insert(names, name)
    end
    local allTypes = {}
    for name in pairs(constructors) do
        table.insert(allTypes, name)
    end
    table.sort(allTypes)
    local types = flatten_types(root)

    local inputs, seen = {}, {}
    local counts = {content = #names, typed = 0, roots = 0, forced = 0}
    local function add(value)
        local text = encode(value)
        if not seen[text] then
            seen[text] = true
            table.insert(inputs, value)
            return true
        end
        return false
    end
    for _, name in ipairs(names) do
        for variant = 0, VARIANTS - 1 do
            add(build_message(name, variant, nil))
        end
    end
    for _, typ in ipairs(types) do
        for _, name in ipairs(results[typ] or {}) do
            for variant = 0, VARIANTS - 1 do
                if add(build_object(name, variant)) then
                    counts.typed = counts.typed + 1
                end
            end
        end
    end
    for _, name in ipairs(ROOTS) do
        if constructors[name] then
            for variant = 0, VARIANTS - 1 do
                if add(build_object(name, variant)) then
                    counts.roots = counts.roots + 1
                end
            end
        end
    end
    for _, name in ipairs(names) do
        for _, typ in ipairs(types) do
            for _, ctor in ipairs(results[typ] or {}) do
                local message = build_message(name, 0, {[typ] = ctor})
                if encode(message):find('"@type":"' .. ctor .. '"', 1, true) and add(message) then
                    counts.forced = counts.forced + 1
                end
            end
        end
    end
    math.randomseed(SEED)
    for _ = 1, MUTANTS do
        local base = inputs[math.random(#inputs)]
        local mutant = clone(base)
        for _ = 1, math.random(1, 3) do
            mutate(mutant, names, allTypes)
        end
        table.insert(inputs, mutant)
    end
    local retyped = {}
    for _, input in ipairs(inputs) do
        for _, replacement in ipairs({7, NULL}) do
            local copy = clone(input)
            retype(copy, replacement)
            table.insert(retyped, copy)
        end
    end
    for _, copy in ipairs(retyped) do
        table.insert(inputs, copy)
    end
    local lines = {}
    for _, input in ipairs(inputs) do
        table.insert(lines, encode(input))
    end
    counts.total = #inputs
    counts.types = #types
    return "[" .. table.concat(lines, ",\n") .. "]\n", counts
end

local function must(program, args)
    local failure = nil
    try {
        function ()
            os.execv(program, args)
        end,
        catch {
            function (errors)
                failure = errors or "exit status is not zero"
            end
        }
    }
    if failure then
        raise(string.format("%s failed: %s", program, tostring(failure)))
    end
end

local function flags_of(flagsFile)
    local flags = {}
    for flag in io.readfile(flagsFile):gmatch("%S+") do
        table.insert(flags, flag)
    end
    return flags
end

local function compile(source, output, flags)
    local args = {"clang", "-fobjc-arc", "-Wall", "-Wextra", "-c", source, "-o", output}
    for _, flag in ipairs(flags) do
        table.insert(args, flag)
    end
    must("xcrun", args)
end

local function base_flags_of(flags, root, baseTree)
    local mapped = {}
    local sourceRoot = path.join(root, "src") .. "/"
    for _, flag in ipairs(flags) do
        local dir = flag:match("^%-I(.+)$")
        if dir and dir:sub(1, #sourceRoot) == sourceRoot then
            table.insert(mapped, "-I" .. path.join(baseTree, "src", dir:sub(#sourceRoot + 1)))
        else
            table.insert(mapped, flag)
        end
    end
    return mapped
end

local function symbols_of(object, flag)
    local names = {}
    for line in os.iorunv("xcrun", {"nm", flag, object}):gmatch("[^\n]+") do
        table.insert(names, line:match("(%S+)$"))
    end
    return names
end

local function link_closure(root, objects)
    local definers = {}
    for _, object in ipairs(objects) do
        for _, name in ipairs(symbols_of(object, "-gU")) do
            definers[name] = definers[name] or {}
            table.insert(definers[name], object)
        end
    end
    local queue, seen = {root}, {[root] = true}
    local index = 1
    while index <= #queue do
        for _, name in ipairs(symbols_of(queue[index], "-u")) do
            for _, object in ipairs(definers[name] or {}) do
                if not seen[object] then
                    seen[object] = true
                    table.insert(queue, object)
                end
            end
        end
        index = index + 1
    end
    return queue
end

local function link(output, objects)
    local args = {"clang", "-o", output}
    for _, object in ipairs(objects) do
        table.insert(args, object)
    end
    for _, item in ipairs({"-framework", "Foundation", "-framework", "CoreGraphics", "-framework", "CoreText",
        "-framework", "Security", "-framework", "SystemConfiguration", "-lc++", "-lz"}) do
        table.insert(args, item)
    end
    must("xcrun", args)
end

local function ends_with(text, suffix)
    return text:sub(-#suffix) == suffix
end

local function changed_sources(base)
    local listing = os.iorunv("git", {"diff", "--name-only", base, "--", "src"})
    local files = {}
    for line in listing:gmatch("[^\n]+") do
        if line:match("%.mm?$") then
            table.insert(files, line)
        end
    end
    return files
end

local function run_binary(binary, inputs, output)
    must(binary, {inputs, output})
    return io.readfile(output)
end

function main(base, objdir, flagsFile, scratch)
    local root = os.curdir()
    scratch = path.absolute(scratch)
    objdir = path.absolute(objdir)
    local schema = io.readfile(path.join(root, "tdlib", "td_api.tl"))
    local inputsText, counts = generate_inputs(path.absolute(root), schema)
    os.mkdir(scratch)
    local inputsPath = path.join(scratch, "inputs.json")
    io.writefile(inputsPath, inputsText)

    local flags = flags_of(flagsFile)
    local harness = path.join(scratch, "harness.o")
    compile(path.join(root, "tests", "flatten_equivalence", "tg_flatten_equivalence_main.m"), harness, flags)

    local baseTree = path.join(scratch, "base")
    os.rm(baseTree)
    os.mkdir(baseTree)
    local archive = path.join(scratch, "base.tar")
    must("git", {"archive", "--format=tar", "-o", archive, base, "src"})
    must("tar", {"-xf", archive, "-C", baseTree})
    local baseFlags = base_flags_of(flags, root, baseTree)

    local changed = {}
    local oldObjects = {}
    local replaced = {}
    local oldOutputDir = path.join(scratch, "old")
    os.mkdir(oldOutputDir)
    for _, relative in ipairs(changed_sources(base)) do
        local stem = relative:gsub("/", "__")
        if os.isfile(path.join(baseTree, relative)) and os.isfile(path.join(objdir, "tests__..__" .. stem .. ".o")) then
            table.insert(replaced, stem .. ".o")
            local object = path.join(oldOutputDir, stem .. ".o")
            compile(path.join(baseTree, relative), object, baseFlags)
            table.insert(oldObjects, object)
            table.insert(changed, relative)
        else
            print("equivalence: not in the host build, not compared: " .. relative)
        end
    end

    local newObjects, oldLink = {}, {}
    for _, object in ipairs(os.files(path.join(objdir, "*.o"))) do
        local name = path.filename(object)
        local isReplaced = false
        for _, suffix in ipairs(replaced) do
            if ends_with(name, suffix) then
                isReplaced = true
            end
        end
        if name ~= "tests__host_tests_main.m.o" then
            table.insert(newObjects, object)
            if not isReplaced then
                table.insert(oldLink, object)
            end
        end
    end
    table.insert(newObjects, harness)
    for _, object in ipairs(oldObjects) do
        table.insert(oldLink, object)
    end
    table.insert(oldLink, harness)

    local newBinary = path.join(scratch, "equiv-new")
    local oldBinary = path.join(scratch, "equiv-old")
    local newLinked = link_closure(harness, newObjects)
    local oldLinked = link_closure(harness, oldLink)
    print(string.format("equivalence: linked %d of %d objects in the new build, %d of %d in the old build", #newLinked, #newObjects, #oldLinked, #oldLink))
    link(newBinary, newLinked)
    link(oldBinary, oldLinked)

    local newOutput = run_binary(newBinary, inputsPath, path.join(scratch, "new.txt"))
    local oldOutput = run_binary(oldBinary, inputsPath, path.join(scratch, "old.txt"))

    local oldLines, newLines = {}, {}
    for line in oldOutput:gmatch("[^\n]+") do
        table.insert(oldLines, line)
    end
    for line in newOutput:gmatch("[^\n]+") do
        table.insert(newLines, line)
    end
    local mismatches, newThrows, oldThrows, allowed = 0, 0, 0, 0
    local inputsThrowing = 0
    for index = 1, #oldLines do
        local oldFields, newFields = {}, {}
        for field in (oldLines[index] .. "\t"):gmatch("([^\t]*)\t") do table.insert(oldFields, field) end
        for field in ((newLines[index] or "") .. "\t"):gmatch("([^\t]*)\t") do table.insert(newFields, field) end
        local threwHere = false
        for probe = 2, #oldFields do
            local old, new = oldFields[probe], newFields[probe] or ""
            if old:find("!", 1, true) then
                oldThrows = oldThrows + 1
                threwHere = true
            end
            if new:find("!", 1, true) then
                newThrows = newThrows + 1
                if newThrows <= 5 then
                    print("new build throws at input " .. (index - 1) .. " probe " .. (probe - 2))
                    print("  new " .. new:sub(1, 200))
                end
            end
            if old ~= new then
                if old:find("!", 1, true) then
                    allowed = allowed + 1
                else
                    mismatches = mismatches + 1
                    if mismatches <= 5 then
                        print("differs at input " .. (index - 1) .. " probe " .. (probe - 2))
                        print("  old " .. old:sub(1, 400))
                        print("  new " .. new:sub(1, 400))
                    end
                end
            end
        end
        if threwHere then inputsThrowing = inputsThrowing + 1 end
    end
    print(string.format("equivalence: %d inputs (%d content names x %d variants, %d typed objects of %d kinds, %d roots, %d forced messages, %d mutants)",
        counts.total, counts.content, VARIANTS, counts.typed, counts.types, counts.roots, counts.forced, MUTANTS))
    print(string.format("equivalence: %d lines compared, %d probes each", #oldLines, PROBES))
    print(string.format("equivalence: sources rebuilt from %s: %d", base, #changed))
    for _, relative in ipairs(changed) do
        print("  " .. relative)
    end
    print(string.format("equivalence: inputs where the old build threw in a probe: %d (%d probes)", inputsThrowing, oldThrows))
    print(string.format("equivalence: probes the old build threw in and the new build differs in: %d (allowed)", allowed))
    print(string.format("equivalence: probes the new build threw in: %d (required 0)", newThrows))
    print(string.format("equivalence: mismatches where the old build did not throw: %d (required 0)", mismatches))
    if mismatches > 0 or newThrows > 0 or #oldLines ~= #newLines then
        raise("equivalence failed")
    end
end

local schema = import("lib.tdlib_schema", {rootdir = path.join(os.scriptdir(), "..")})
local json = import("core.base.json")

local PARAM = {int32 = "int", int53 = "long long", int64 = "long long", double = "double", Bool = "BOOL", string = "NSString *", bytes = "NSString *"}

local function parse(projectdir)
    return schema.parse(io.readfile(path.join(projectdir, "tdlib", "td_api.tl")))
end

local function unwrap(token)
    local depth, base = 0, token
    while true do
        local inner = base:match("^vector<(.+)>$")
        if not inner then
            return depth, base
        end
        depth = depth + 1
        base = inner
    end
end

local function referenced_constructors(projectdir)
    local names, seen = {}, {}
    for _, file in ipairs(os.files(path.join(projectdir, "demo", "mock", "*"))) do
        for name in io.readfile(file):gmatch("TGDemoTD_([%w_]+)") do
            if not seen[name] then
                seen[name] = true
                names[#names + 1] = name
            end
        end
    end
    table.sort(names)
    return names
end

local function closure(tl, projectdir)
    local classes, ctors, queue = {}, {}, {}
    local function mark_ctor(name)
        if not ctors[name] then
            ctors[name] = true
            queue[#queue + 1] = {ctor = name}
        end
    end
    local function visit(token)
        local _, base = unwrap(token)
        if PARAM[base] then
            return
        end
        if tl.classes[base] then
            if not classes[base] then
                classes[base] = true
                queue[#queue + 1] = {class = base}
            end
        elseif tl.by_name[base] and tl.by_name[base].section == "types" then
            mark_ctor(base)
        else
            raise("demo typed answers: field type %s is neither a class nor a constructor", token)
        end
    end
    local mocked = {}
    for name in pairs(json.decode(io.readfile(path.join(projectdir, "tdlib", "fake.json"))).operations) do
        mocked[#mocked + 1] = name
    end
    table.sort(mocked)
    for _, name in ipairs(mocked) do
        visit(tl.by_name[name].result)
    end
    for _, name in ipairs(referenced_constructors(projectdir)) do
        if not (tl.by_name[name] and tl.by_name[name].section == "types") then
            raise("demo typed answers: TGDemoTD_%s names no constructor in td_api.tl", name)
        end
        mark_ctor(name)
    end
    while #queue > 0 do
        local item = table.remove(queue)
        if item.class then
            for _, ctor in ipairs(tl.classes[item.class]) do
                mark_ctor(ctor.name)
            end
        else
            for _, field in ipairs(tl.by_name[item.ctor].fields) do
                visit(field.type)
            end
        end
    end
    local names = {}
    for name in pairs(ctors) do
        names[#names + 1] = name
    end
    table.sort(names)
    return names
end

local function constructor_fields(tl, name)
    return tl.by_name[name].fields
end

local function accepted_class(tl, base)
    if tl.classes[base] then
        local names = {}
        for _, ctor in ipairs(tl.classes[base]) do
            names[#names + 1] = ctor.name
        end
        table.sort(names)
        return base, names
    end
    return base, {base}
end

local function membership_source(tl, names)
    local expected = {}
    for _, name in ipairs(names) do
        for _, field in ipairs(constructor_fields(tl, name)) do
            local _, base = unwrap(field.type)
            if not PARAM[base] then
                expected[base] = true
            end
        end
    end
    local keys = {}
    for key in pairs(expected) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    local out = {}
    for _, key in ipairs(keys) do
        local _, members = accepted_class(tl, key)
        local quoted = {}
        for index, member in ipairs(members) do
            quoted[index] = '@"' .. member .. '"'
        end
        out[#out + 1] = string.format('            @"%s": [NSSet setWithObjects:%s, nil],', key, table.concat(quoted, ", "))
    end
    return out
end

local HELPERS = [[
static void TGDemoTDRequired(id value, NSString *constructor, NSString *field) {
	if (!value)
		[NSException raise:NSInvalidArgumentException format:@"demo: %@.%@ is required", constructor, field];
}

static void TGDemoTDAccept(id value, NSString *expected, NSString *constructor, NSString *field) {
	NSString *type = [value isKindOfClass:NSDictionary.class] ? [value objectForKey:@"@type"] : nil;
	if (![type isKindOfClass:NSString.class] || ![TGDemoTDAcceptedTypes()[expected] containsObject:type])
		[NSException raise:NSInvalidArgumentException format:@"demo: %@.%@ expects %@, got %@", constructor, field, expected, type];
}

static void TGDemoTDAcceptVector(NSArray *values, NSUInteger depth, NSString *expected, NSString *constructor, NSString *field) {
	for (id value in values) {
		if (depth == 0)
			TGDemoTDAccept(value, expected, constructor, field);
		else
			TGDemoTDAcceptVector(value, depth - 1, expected, constructor, field);
	}
}
]]

local function field_statements(ctor, field)
    local depth, base = unwrap(field.type)
    local name = field.name
    local variable = "f_" .. name
    local key = string.format('@"%s"', name)
    local where = string.format('@"%s", @"%s"', ctor, name)
    if depth > 0 then
        local lines = {string.format("    TGDemoTDRequired(%s, %s);", variable, where)}
        if not PARAM[base] then
            lines[#lines + 1] = string.format("    TGDemoTDAcceptVector(%s, %d, @\"%s\", %s);", variable, depth - 1, base, where)
        end
        lines[#lines + 1] = string.format("    object[%s] = %s;", key, variable)
        return lines, string.format("NSArray *%s", variable)
    end
    if base == "int64" then
        return {string.format('    object[%s] = [NSString stringWithFormat:@"%%lld", %s];', key, variable)}, string.format("%s %s", PARAM[base], variable)
    end
    if base == "int32" or base == "int53" or base == "double" or base == "Bool" then
        return {string.format("    object[%s] = @(%s);", key, variable)}, string.format("%s %s", PARAM[base], variable)
    end
    if base == "string" or base == "bytes" then
        return {
            string.format("    TGDemoTDRequired(%s, %s);", variable, where),
            string.format("    object[%s] = %s;", key, variable),
        }, string.format("NSString *%s", variable)
    end
    return {
        string.format("    if (%s) {", variable),
        string.format("        TGDemoTDAccept(%s, @\"%s\", %s);", variable, base, where),
        string.format("        object[%s] = %s;", key, variable),
        "    }",
    }, string.format("NSDictionary *_Nullable %s", variable)
end

local function builder(tl, name)
    local ctor = tl.by_name[name]
    local params, body = {}, {}
    for _, field in ipairs(ctor.fields) do
        local statements, param = field_statements(name, field)
        params[#params + 1] = param
        for _, line in ipairs(statements) do
            body[#body + 1] = line
        end
    end
    local signature = string.format("NSDictionary *TGDemoTD_%s(%s)", name, #params == 0 and "void" or table.concat(params, ", "))
    return signature, body
end

function outputs(projectdir)
    local tl = parse(projectdir)
    local names = closure(tl, projectdir)
    local header = {"#import <Foundation/Foundation.h>", "", "NS_ASSUME_NONNULL_BEGIN"}
    local membership = {"static NSDictionary<NSString *, NSSet<NSString *> *> *TGDemoTDAcceptedTypes(void) {", "    static NSDictionary<NSString *, NSSet<NSString *> *> *accepted;", "    static dispatch_once_t once;", "    dispatch_once(&once, ^{", "        accepted = @{"}
    for _, line in ipairs(membership_source(tl, names)) do
        membership[#membership + 1] = line
    end
    membership[#membership + 1] = "        };"
    membership[#membership + 1] = "    });"
    membership[#membership + 1] = "    return accepted;"
    membership[#membership + 1] = "}"
    local source = {"#import \"tg_demo_typed.h\"", "", table.concat(membership, "\n"), "", HELPERS}
    for _, name in ipairs(names) do
        local signature, body = builder(tl, name)
        header[#header + 1] = signature .. ";"
        local lines = {signature .. " {", "    NSMutableDictionary *object = [NSMutableDictionary dictionary];", string.format('    object[@"@type"] = @"%s";', name)}
        for _, line in ipairs(body) do
            lines[#lines + 1] = line
        end
        lines[#lines + 1] = "    return object;"
        lines[#lines + 1] = "}"
        table.insert(source, table.concat(lines, "\n"))
        table.insert(source, "")
    end
    header[#header + 1] = "NS_ASSUME_NONNULL_END"
    return {
        ["tg_demo_typed.h"] = table.concat(header, "\n") .. "\n",
        ["tg_demo_typed.m"] = table.concat(source, "\n") .. "\n",
    }, names
end

function builders(projectdir)
    local _, names = outputs(projectdir)
    return names
end

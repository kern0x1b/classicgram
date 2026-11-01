local reader = import("spec.reader", {rootdir = path.join(os.scriptdir(), "..", "uigen")})
local sorted_keys = reader.sorted_keys

local function cap(name)
    return name:sub(1, 1):upper() .. name:sub(2)
end

local function strip(t)
    return (t:gsub("%?$", ""))
end

local function last(key)
    return key:match("([^%.]+)$")
end

local function ctype(t, seam, row)
    t = strip(t)
    if t:sub(-2) == "[]" or t == "list" then
        return "NSArray *"
    elseif t == "row" then
        return row .. " *"
    elseif t == "string" then
        return "NSString *"
    elseif t == "bool" then
        return "BOOL"
    elseif t == "double" then
        return "double"
    elseif t == "int64" then
        return "long long"
    elseif t == "object" then
        return "id"
    end
    return seam.types[t].class .. " *"
end

local function declaration(ctype_name, name)
    if ctype_name:sub(-1) == "*" then
        return ctype_name .. name
    end
    return ctype_name .. " " .. name
end

local function default_of(t)
    t = strip(t)
    if t == "bool" then
        return "NO"
    elseif t == "double" or t == "int64" then
        return "0"
    end
    return "nil"
end

local function return_default(returns)
    if returns == "void" then
        return nil
    elseif returns == "BOOL" then
        return "return NO;"
    elseif returns == "NSString *" or returns:sub(-2) == " *" then
        return "return nil;"
    end
    return "return 0;"
end

local function selfref(depth)
    return depth == 0 and "self" or ("strongSelf" .. depth)
end

local function expand(text, depth)
    return (text:gsub("@SELF@", selfref(depth)))
end

local function lines_new()
    local lines = {items = {}}
    function lines:add(level, text)
        self.items[#self.items + 1] = string.rep("\t", level) .. text
    end
    function lines:blank()
        self.items[#self.items + 1] = ""
    end
    return lines
end

local function failure_lines(ctx, method, selfvar, level, out)
    if method.record.kind == "load" then
        out:add(level, selfvar .. ".loadFinished = YES;")
        out:add(level, selfvar .. ".loadFailed = YES;")
    end
    out:add(level, "completion([NSError errorWithDomain:@\"" .. ctx.name .. "Bridge\" code:0 userInfo:nil]);")
end

local function map_lines(maps, depth, level, ctx, out)
    for _, map in ipairs(maps) do
        if map.each then
            local var = last(map.target.key) .. "Mapped"
            local source = expand(map.source, depth)
            out:add(level, "NSMutableArray *" .. var .. " = [NSMutableArray arrayWithCapacity:" .. source .. ".count];")
            out:add(level, "for (" .. ctype(map.element, ctx.seam) .. var .. "Element in " .. source .. ")")
            out:add(level + 1, "[" .. var .. " addObject:" .. map.via .. "(" .. var .. "Element)];")
            out:add(level, expand(map.target.expr, depth) .. " = " .. var .. ";")
        elseif map.via then
            local args = {}
            for index, arg in ipairs(map.args) do
                args[index] = expand(arg, depth)
            end
            local joined = table.concat(args, ", ")
            if #map.outs == 1 then
                out:add(level, expand(map.targets and map.targets[1].expr or map.target.expr, depth) .. " = " .. map.via .. "(" .. joined .. ");")
            else
                local vars, pointers = {}, {}
                for index, target in ipairs(map.targets) do
                    vars[index] = last(target.key) .. "Mapped"
                    pointers[index] = "&" .. vars[index]
                    out:add(level, declaration(ctype(map.outs[index], ctx.seam, ctx.row), vars[index]) .. " = " .. default_of(map.outs[index]) .. ";")
                end
                local all = joined ~= "" and (joined .. ", ") or ""
                out:add(level, map.via .. "(" .. all .. table.concat(pointers, ", ") .. ");")
                for index, target in ipairs(map.targets) do
                    out:add(level, expand(target.expr, depth) .. " = " .. vars[index] .. ";")
                end
            end
        else
            out:add(level, expand(map.target.expr, depth) .. " = " .. expand(map.expr, depth) .. ";")
        end
    end
end

local emit_chain

local function finish_lines(method, depth, level, ctx, out)
    local selfvar = selfref(depth)
    map_lines(method.maps, depth, level, ctx, out)
    if method.record.kind == "load" then
        out:add(level, selfvar .. ".loadFinished = YES;")
        out:add(level, selfvar .. ".loadFailed = NO;")
    end
    out:add(level, "[" .. selfvar .. " after" .. cap(method.name) .. "];")
    out:add(level, "completion(nil);")
end

local function emit_call(method, index, depth, level, ctx, out)
    local step = method.steps[index]
    local d = depth + 1
    local cls = ctx.seam.types[step.output].class
    local init = step.sender.init == "init" and "init" or (step.sender.init .. expand(step.arg, depth))
    out:add(level, "[" .. ctx.client .. " " .. ctx.send .. ":[[" .. step.sender.class .. " alloc] " .. init .. "]")
    out:add(level + 1, ctx.completion .. ":^(" .. cls .. " *" .. step.id .. ", " .. ctx.error .. " *error) {")
    out:add(level + 2, ctx.name .. "BridgeBase *strongSelf" .. d .. " = weakSelf;")
    out:add(level + 2, "if (!strongSelf" .. d .. ")")
    out:add(level + 3, "return;")
    out:add(level + 2, "if (error != nil) {")
    failure_lines(ctx, method, "strongSelf" .. d, level + 3, out)
    out:add(level + 3, "return;")
    out:add(level + 2, "}")
    emit_chain(method, index + 1, d, level + 2, ctx, out)
    out:add(level + 1, "}];")
end

local function emit_each(method, index, depth, level, ctx, out)
    local step = method.steps[index]
    local d = depth + 1
    local id = step.id
    local ids = id .. "Ids"
    local cls = ctx.seam.types[step.output].class
    local init = step.sender.init == "init" and "init" or (step.sender.init .. "elementId")
    out:add(level, "NSArray *" .. ids .. " = " .. expand(step.source, depth) .. ";")
    out:add(level, "NSMutableArray *" .. id .. " = [NSMutableArray arrayWithCapacity:" .. ids .. ".count];")
    out:add(level, "for (NSUInteger index = 0; index < " .. ids .. ".count; index++)")
    out:add(level + 1, "[" .. id .. " addObject:[NSNull null]];")
    out:add(level, "__block NSUInteger " .. id .. "Remaining = " .. ids .. ".count;")
    out:add(level, "__block " .. ctx.error .. " *" .. id .. "FirstError = nil;")
    out:add(level, "void (^" .. id .. "Finish)(void) = ^{")
    out:add(level + 1, ctx.name .. "BridgeBase *strongSelf" .. d .. " = weakSelf;")
    out:add(level + 1, "if (!strongSelf" .. d .. ")")
    out:add(level + 2, "return;")
    emit_chain(method, index + 1, d, level + 1, ctx, out)
    out:add(level, "};")
    out:add(level, "if (" .. ids .. ".count == 0)")
    out:add(level + 1, id .. "Finish();")
    out:add(level, "for (NSUInteger index = 0; index < " .. ids .. ".count; index++) {")
    out:add(level + 1, "long long elementId = [" .. ids .. "[index] longLongValue];")
    if step.cache then
        out:add(level + 1, "id cached = [" .. selfref(depth) .. " " .. step.cache .. ":elementId];")
        out:add(level + 1, "if (cached) {")
        out:add(level + 2, id .. "[index] = cached;")
        out:add(level + 2, "if (--" .. id .. "Remaining == 0)")
        out:add(level + 3, id .. "Finish();")
        out:add(level + 2, "continue;")
        out:add(level + 1, "}")
    end
    out:add(level + 1, "NSUInteger elementIndex = index;")
    out:add(level + 1, "[" .. ctx.client .. " " .. ctx.send .. ":[[" .. step.sender.class .. " alloc] " .. init .. "]")
    out:add(level + 2, ctx.completion .. ":^(" .. cls .. " *" .. id .. "Element, " .. ctx.error .. " *error) {")
    out:add(level + 3, ctx.name .. "BridgeBase *strongSelf" .. d .. " = weakSelf;")
    out:add(level + 3, "if (!strongSelf" .. d .. ")")
    out:add(level + 4, "return;")
    out:add(level + 3, "if (error && !" .. id .. "FirstError)")
    out:add(level + 4, id .. "FirstError = error;")
    out:add(level + 3, "if (!error)")
    out:add(level + 4, id .. "[elementIndex] = " .. id .. "Element;")
    out:add(level + 3, "if (--" .. id .. "Remaining > 0)")
    out:add(level + 4, "return;")
    out:add(level + 3, "if (" .. id .. "FirstError) {")
    failure_lines(ctx, method, "strongSelf" .. d, level + 4, out)
    out:add(level + 4, "return;")
    out:add(level + 3, "}")
    out:add(level + 3, id .. "Finish();")
    out:add(level + 2, "}];")
    out:add(level + 1, "}")
end

local function emit_escape(method, index, depth, level, ctx, out)
    local step = method.steps[index]
    local d = depth + 1
    out:add(level, "[" .. selfref(depth) .. " " .. step.hook .. ":^(" .. ctype(step.output, ctx.seam) .. step.id .. ", " .. ctx.error .. " *error) {")
    out:add(level + 1, ctx.name .. "BridgeBase *strongSelf" .. d .. " = weakSelf;")
    out:add(level + 1, "if (!strongSelf" .. d .. ")")
    out:add(level + 2, "return;")
    out:add(level + 1, "if (error != nil) {")
    failure_lines(ctx, method, "strongSelf" .. d, level + 2, out)
    out:add(level + 2, "return;")
    out:add(level + 1, "}")
    emit_chain(method, index + 1, d, level + 1, ctx, out)
    out:add(level, "}];")
end

function emit_chain(method, index, depth, level, ctx, out)
    local step = method.steps[index]
    if not step then
        finish_lines(method, depth, level, ctx, out)
    elseif step.escape then
        emit_escape(method, index, depth, level, ctx, out)
    elseif step.each then
        emit_each(method, index, depth, level, ctx, out)
    else
        emit_call(method, index, depth, level, ctx, out)
    end
end

local function parameter_names(record)
    local names = {}
    for _, part in ipairs(record.parts or {}) do
        if part.name and part.type then
            names[#names + 1] = part.name
        end
    end
    return names
end

local function raising_body(method, out)
    for _, name in ipairs(parameter_names(method.record)) do
        out:add(1, "(void)" .. name .. ";")
    end
    out:add(1, "[NSException raise:NSInternalInconsistencyException format:@\"not implemented: %@ %@\", NSStringFromClass([self class]), NSStringFromSelector(_cmd)];")
    local default = return_default(method.record.returns)
    if default then
        out:add(1, default)
    end
end

local function method_signature(method)
    return "- (" .. method.record.returns .. ")" .. method.record.declaration .. " {"
end

local function emit_method(method, ctx, out)
    out:add(0, method_signature(method))
    if method.mode == "steps" then
        out:add(1, "__weak typeof(self) weakSelf = self;")
        out:add(1, "if (![self before" .. cap(method.name) .. "]) {")
        out:add(2, "completion(nil);")
        out:add(2, "return;")
        out:add(1, "}")
        emit_chain(method, 1, 0, 1, ctx, out)
    elseif method.mode == "assign" then
        for _, assign in ipairs(method.assigns) do
            out:add(1, expand(assign.target, 0) .. " = " .. expand(assign.value, 0) .. ";")
        end
    elseif method.mode == "toggle" then
        local toggle = method.toggle
        out:add(1, "for (" .. ctx.row .. " *row in " .. expand(toggle.list, 0) .. ") {")
        out:add(2, "if (row." .. toggle.key .. " == " .. toggle.arg .. "." .. toggle.key .. ")")
        out:add(3, "row." .. toggle.field .. " = !row." .. toggle.field .. ";")
        out:add(1, "}")
    else
        raising_body(method, out)
    end
    out:add(0, "}")
    out:blank()
end

local function escape_steps(plan)
    local found = {}
    for _, method in ipairs(plan.methods) do
        for _, step in ipairs(method.steps) do
            if step.escape then
                found[#found + 1] = step
            end
        end
    end
    return found
end

local function emit_hook_defaults(plan, ctx, out)
    for _, name in ipairs(sorted_keys(plan.session)) do
        out:add(0, "- (" .. ctype(plan.session[name], ctx.seam) .. ")session" .. cap(name) .. " {")
        out:add(1, "[NSException raise:NSInternalInconsistencyException format:@\"not implemented: %@ session" .. cap(name) .. "\", NSStringFromClass([self class])];")
        out:add(1, "return " .. default_of(plan.session[name]) .. ";")
        out:add(0, "}")
        out:blank()
    end
    for _, method in ipairs(plan.methods) do
        if method.mode == "steps" then
            out:add(0, "- (BOOL)before" .. cap(method.name) .. " {")
            out:add(1, "return YES;")
            out:add(0, "}")
            out:blank()
            out:add(0, "- (void)after" .. cap(method.name) .. " {")
            out:add(0, "}")
            out:blank()
        end
    end
    for _, name in ipairs(plan.caches) do
        out:add(0, "- (id)" .. name .. ":(long long)elementId {")
        out:add(1, "return nil;")
        out:add(0, "}")
        out:blank()
    end
    for _, step in ipairs(escape_steps(plan)) do
        out:add(0, "- (void)" .. step.hook .. ":(void (^)(" .. ctype(step.output, ctx.seam) .. step.id .. ", " .. ctx.error .. " *error))completion {")
        out:add(1, "[NSException raise:NSInternalInconsistencyException format:@\"not implemented: %@ %@\", NSStringFromClass([self class]), NSStringFromSelector(_cmd)];")
        out:add(0, "}")
        out:blank()
    end
end

local function header_lines(plan, ctx)
    local out = lines_new()
    out:add(0, "#import <Foundation/Foundation.h>")
    out:add(0, "#import \"" .. ctx.name .. "Bridge.h\"")
    out:add(0, "#import \"" .. ctx.name .. "Content.h\"")
    out:add(0, "@class TDError;")
    out:blank()
    out:add(0, "@interface " .. ctx.name .. "BridgeBase : NSObject <" .. ctx.name .. "Bridge>")
    out:blank()
    out:add(0, "@property (nonatomic, readonly) " .. ctx.name .. "Content *content;")
    local loads = false
    for _, method in ipairs(plan.methods) do
        if method.record.kind == "load" then
            loads = true
        end
    end
    if loads then
        out:add(0, "@property (nonatomic, assign) BOOL loadFinished;")
        out:add(0, "@property (nonatomic, assign) BOOL loadFailed;")
    end
    for _, name in ipairs(sorted_keys(plan.state)) do
        local t = plan.state[name]
        local attribute = (strip(t) == "string" or t:sub(-2) == "[]") and "copy" or "assign"
        out:add(0, "@property (nonatomic, " .. attribute .. ") " .. ctype(t, ctx.seam) .. (ctype(t, ctx.seam):sub(-1) == "*" and "" or " ") .. name .. ";")
    end
    out:blank()
    for _, name in ipairs(sorted_keys(plan.session)) do
        out:add(0, "- (" .. ctype(plan.session[name], ctx.seam) .. ")session" .. cap(name) .. ";")
    end
    for _, method in ipairs(plan.methods) do
        if method.mode == "steps" then
            out:add(0, "- (BOOL)before" .. cap(method.name) .. ";")
            out:add(0, "- (void)after" .. cap(method.name) .. ";")
        end
    end
    for _, name in ipairs(plan.caches) do
        out:add(0, "- (id)" .. name .. ":(long long)elementId;")
    end
    for _, step in ipairs(escape_steps(plan)) do
        out:add(0, "- (void)" .. step.hook .. ":(void (^)(" .. ctype(step.output, ctx.seam) .. step.id .. ", " .. ctx.error .. " *error))completion;")
    end
    out:blank()
    out:add(0, "@end")
    return out
end

local function source_lines(plan, ctx)
    local out = lines_new()
    local imports = {}
    local seen = {}
    for _, name in ipairs(sorted_keys(plan.converters)) do
        local header = path.filename(plan.converters[name].header)
        if not seen[header] then
            seen[header] = true
            imports[#imports + 1] = header
        end
    end
    out:add(0, "#import \"" .. ctx.name .. "BridgeBase.h\"")
    out:add(0, "#import \"" .. ctx.name .. "Content.h\"")
    if ctx.row then
        out:add(0, "#import \"" .. ctx.name .. "Row.h\"")
    end
    for _, header in ipairs(ctx.imports) do
        out:add(0, "#import \"" .. header .. "\"")
    end
    for _, header in ipairs(imports) do
        out:add(0, "#import \"" .. header .. "\"")
    end
    out:blank()
    out:add(0, "@implementation " .. ctx.name .. "BridgeBase")
    out:blank()
    out:add(0, "- (instancetype)init {")
    out:add(1, "self = [super init];")
    out:add(1, "if (self) {")
    out:add(2, "_content = [[" .. ctx.name .. "Content alloc] init];")
    for _, field in ipairs(sorted_keys(ctx.items_of)) do
        out:add(2, "_content." .. field .. " = @[];")
    end
    out:add(1, "}")
    out:add(1, "return self;")
    out:add(0, "}")
    out:blank()
    emit_hook_defaults(plan, ctx, out)
    for _, method in ipairs(plan.methods) do
        emit_method(method, ctx, out)
    end
    out:add(0, "@end")
    return out
end

local function row_files(ctx)
    local header = lines_new()
    header:add(0, "#import <Foundation/Foundation.h>")
    header:add(0, "#import \"" .. ctx.name .. "Bridge.h\"")
    header:blank()
    header:add(0, "@interface " .. ctx.name .. "Row : NSObject <" .. ctx.name .. "Item>")
    header:blank()
    for _, property in ipairs(ctx.properties) do
        header:add(0, "@property (nonatomic, readwrite, " .. property.attribute .. ") " .. property.declaration .. ";")
    end
    header:blank()
    header:add(0, "@end")
    local source = lines_new()
    source:add(0, "#import \"" .. ctx.name .. "Row.h\"")
    source:blank()
    source:add(0, "@implementation " .. ctx.name .. "Row")
    source:blank()
    source:add(0, "@end")
    return {[ctx.name .. "Row.h"] = table.concat(header.items, "\n") .. "\n", [ctx.name .. "Row.m"] = table.concat(source.items, "\n") .. "\n"}
end

function emit_screen(plan, screen, seam, config)
    local name = screen.shape.name
    local ctx = {
        name = name,
        seam = seam,
        client = config.client,
        send = config.send,
        completion = config.completion,
        error = config.error,
        imports = config.imports,
        items_of = {},
        row = #(screen.shape.items or {}) > 0 and (name .. "Row") or nil,
        properties = screen.shape.items or {},
    }
    for _, field in ipairs(sorted_keys(screen.report.content or {})) do
        if type(screen.report.content[field]) == "table" then
            ctx.items_of[field] = true
        end
    end
    local base = header_lines(plan, ctx)
    local impl = source_lines(plan, ctx)
    local files = {
        [name .. "BridgeBase.h"] = table.concat(base.items, "\n") .. "\n",
        [name .. "BridgeBase.m"] = table.concat(impl.items, "\n") .. "\n",
    }
    if ctx.row then
        for file, text in pairs(row_files(ctx)) do
            files[file] = text
        end
    end
    local notes = {hooks = {}, unbound = {}}
    for _, step in ipairs(escape_steps(plan)) do
        notes.hooks[#notes.hooks + 1] = step.hook
    end
    for _, method in ipairs(plan.methods) do
        if method.mode == "hook" then
            notes.hooks[#notes.hooks + 1] = method.name
        elseif method.mode == "unbound" then
            notes.unbound[#notes.unbound + 1] = method.name
        end
    end
    return files, notes
end

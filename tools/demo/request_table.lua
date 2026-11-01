local schema = import("schema", {rootdir = path.join(os.scriptdir(), "..", "tdlib")})
local mocked = import("mocked", {rootdir = os.scriptdir()})

local PREFIX = "TGDemoHandle_"

local function schema_functions(projectdir)
    local parsed = schema.parse(io.readfile(path.join(projectdir, "tdlib", "td_api.tl")))
    local names = {}
    for index, item in ipairs(parsed.functions) do
        names[index] = item.name
    end
    return names
end

local function as_set(names)
    local set = {}
    for _, name in ipairs(names) do
        set[name] = true
    end
    return set
end

function functions(projectdir)
    return schema_functions(projectdir)
end

function definitions(projectdir)
    local names = {}
    for _, file in ipairs(os.files(path.join(projectdir, "demo", "mock", "*.m"))) do
        for name in io.readfile(file):gmatch("NSDictionary %*" .. PREFIX .. "(%w+)%(") do
            names[#names + 1] = name
        end
    end
    return names
end

function lint(function_names, mocked_names, handler_names)
    local failures = {}
    local function fail(message)
        failures[#failures + 1] = message
    end
    local known = {}
    for _, name in ipairs(function_names) do
        if known[name] then
            fail("tdlib/td_api.tl declares function " .. name .. " twice")
        end
        known[name] = true
    end
    local listed = {}
    for _, name in ipairs(mocked_names) do
        if listed[name] then
            fail("the mocked list names " .. name .. " twice")
        end
        listed[name] = true
        if not known[name] then
            fail("mocked function " .. name .. " does not exist in tdlib/td_api.tl")
        end
    end
    local defined = {}
    for _, name in ipairs(handler_names) do
        if defined[name] then
            fail("handler " .. PREFIX .. name .. " is defined twice in demo/mock")
        end
        defined[name] = true
        if not listed[name] then
            fail("handler " .. PREFIX .. name .. " is not in tools/demo/mocked.lua, so the request table never calls it")
        end
    end
    for _, name in ipairs(mocked_names) do
        if not defined[name] then
            fail("mocked function " .. name .. " has no handler " .. PREFIX .. name .. " in demo/mock")
        end
    end
    return failures
end

function source(projectdir)
    local function_names = schema_functions(projectdir)
    local known = as_set(function_names)
    local mocked_names = mocked.names()
    local listed = {}
    for _, name in ipairs(mocked_names) do
        if not known[name] then
            raise("demo request table: mocked function %s does not exist in tdlib/td_api.tl", name)
        end
        listed[name] = true
    end
    local out = {'#import "tg_demo_session.h"', ""}
    for _, name in ipairs(mocked_names) do
        out[#out + 1] = "NSDictionary *" .. PREFIX .. name .. "(TGDemoSession *session, NSDictionary *request);"
    end
    out[#out + 1] = ""
    out[#out + 1] = "NSDictionary<NSString *, TGDemoHandler> *TGDemoHandlers(void) {"
    out[#out + 1] = "\tstatic NSDictionary<NSString *, TGDemoHandler> *handlers;"
    out[#out + 1] = "\tstatic dispatch_once_t once;"
    out[#out + 1] = "\tdispatch_once(&once, ^{"
    out[#out + 1] = "\t\thandlers = @{"
    for _, name in ipairs(function_names) do
        if listed[name] then
            out[#out + 1] = string.format('\t\t\t@"%s": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) { return %s%s(session, request); },', name, PREFIX, name)
        else
            out[#out + 1] = string.format('\t\t\t@"%s": TGDemoNotMockedHandler(@"%s"),', name, name)
        end
    end
    out[#out + 1] = "\t\t};"
    out[#out + 1] = "\t});"
    out[#out + 1] = "\treturn handlers;"
    out[#out + 1] = "}"
    return table.concat(out, "\n") .. "\n"
end

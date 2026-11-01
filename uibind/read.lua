local reader = import("spec.reader", {rootdir = path.join(os.scriptdir(), "..", "uigen")})

local function fail(message)
    raise("uibind: " .. message)
end

local function blank_prefix(text, file)
    local _, finish = text:find("export%s+const%s+binding%s*:%s*ScreenBinding%s*=")
    if not finish then
        fail(file .. ": missing 'export const binding: ScreenBinding = {...};'")
    end
    local head = text:sub(1, finish):gsub("[^\n]", " ")
    local body = text:sub(finish + 1):gsub(";(%s*)$", " %1")
    return head .. body
end

function read_binding(file)
    return reader.plain(reader.parse_literal(blank_prefix(io.readfile(file), file), file))
end

function read_json(file)
    return reader.plain(reader.parse_literal(io.readfile(file), file))
end

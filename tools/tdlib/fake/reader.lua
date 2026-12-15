import("core.base.json")
local schema = import("lib.tdlib_schema", {rootdir = path.join(os.scriptdir(), "..", "..")})

function inputs(root)
    local tl = schema.parse(io.readfile(path.join(root, "tdlib", "td_api.tl")))
    local overlay = json.decode(io.readfile(path.join(root, "tdlib", "fake.json")))
    return tl, overlay
end

function sorted_keys(tbl)
    local keys = {}
    for key in pairs(tbl or {}) do
        keys[#keys + 1] = key
    end
    table.sort(keys, function(a, b)
        return tostring(a) < tostring(b)
    end)
    return keys
end

function field_named(item, name)
    for _, f in ipairs(item.fields) do
        if f.name == name then
            return f
        end
    end
    return nil
end

function element_type(typ)
    return typ:match("^vector<(.+)>$")
end

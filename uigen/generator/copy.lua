local SOURCE_PREFIX = "UG"

function rewrite_text(text, prefix)
    return (text:gsub("%f[%w_]" .. SOURCE_PREFIX .. "(%u)", prefix .. "%1"))
end

function rewrite_name(name, prefix)
    return (name:gsub("^" .. SOURCE_PREFIX .. "(%u)", prefix .. "%1"))
end

local function write_if_changed(file, text)
    if os.isfile(file) and io.readfile(file, {encoding = "binary"}) == text then
        return
    end
    io.writefile(file, text, {encoding = "binary"})
end

function copy(root, out, prefix)
    local source = path.join(root, "uigen", "runtime")
    os.mkdir(out)
    local files = os.files(path.join(source, "*"))
    table.sort(files)
    local copied = {}
    for _, file in ipairs(files) do
        local name = path.filename(file)
        if name:match("%.[hm]$") then
            local target = path.join(out, rewrite_name(name, prefix))
            write_if_changed(target, rewrite_text(io.readfile(file, {encoding = "binary"}), prefix))
            table.insert(copied, target)
        end
    end
    for _, stale in ipairs(os.files(path.join(out, "*"))) do
        if not table.contains(copied, stale) then
            os.rm(stale)
        end
    end
    return copied
end

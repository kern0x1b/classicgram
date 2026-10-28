local LOCALIZATION = path.join("src", "Resources", "Localization")
local INDEX = "Localizable.index"
local INDEX_MAGIC = "TGL1"
local HEADER_SIZE = 12
local ROW_SIZE = 16

local function convert_to_binary(file)
    local binary = file .. ".binary"
    os.vrunv("xcrun", {"plutil", "-convert", "binary1", "-o", binary, file})
    os.mv(binary, file)
end

local function byte_less(a, b)
    local length = math.min(#a, #b)
    for index = 1, length do
        local x, y = a:byte(index), b:byte(index)
        if x ~= y then
            return x < y
        end
    end
    return #a < #b
end

local function write_index(strings_file, file)
    local entries = strings_file.parse(strings_file.read(file), file).entries
    table.sort(entries, function (a, b)
        return byte_less(a.key, b.key)
    end)
    local rows, blob = {}, {}
    local offset = HEADER_SIZE + #entries * ROW_SIZE
    for index, entry in ipairs(entries) do
        rows[index] = string.pack("<I4I4I4I4", offset, #entry.key, offset + #entry.key, #entry.value)
        blob[#blob + 1] = entry.key
        blob[#blob + 1] = entry.value
        offset = offset + #entry.key + #entry.value
    end
    local header = string.pack("<c4I4I4", INDEX_MAGIC, #entries, HEADER_SIZE + #entries * ROW_SIZE)
    io.writefile(path.join(path.directory(file), INDEX), header .. table.concat(rows) .. table.concat(blob))
end

function generate(projectdir, outdir)
    local strings_file = import("tools.strings.strings_file", {rootdir = projectdir})
    local source = path.join(projectdir, LOCALIZATION)
    os.rm(outdir)
    os.cp(source, outdir)
    for _, file in ipairs(os.files(path.join(outdir, "*.lproj", "Localizable.strings"))) do
        write_index(strings_file, file)
        convert_to_binary(file)
    end
    return outdir
end

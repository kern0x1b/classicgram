local function has_mappings(im)
    return im.mappings ~= nil and #im.mappings > 0
end

function file_bytes(im, off, n)
    im.handle:seek("set", off)
    return im.handle:read(n) or ""
end

local function unpack_all(fmt, bytes)
    local out = {string.unpack(fmt, bytes)}
    out[#out] = nil
    return table.unpack(out)
end

function unpack_at(im, off, fmt)
    local size = string.packsize(fmt)
    local bytes = file_bytes(im, off, size)
    assert(#bytes == size, "short read at " .. off)
    return unpack_all(fmt, bytes)
end

local function cstring_file(im, start)
    local chunks, pos = {}, start
    while true do
        local chunk = file_bytes(im, pos, 256)
        if chunk == "" then
            break
        end
        local nul = chunk:find("\0", 1, true)
        if nul then
            chunks[#chunks + 1] = chunk:sub(1, nul - 1)
            break
        end
        chunks[#chunks + 1] = chunk
        pos = pos + #chunk
    end
    return table.concat(chunks)
end

local function rstrip_nul(text)
    return (text:gsub("\0+$", ""))
end

local function decode(bytes)
    if utf8.len(bytes) then
        return bytes
    end
    return (bytes:gsub("[\128-\255]", function(_) return "\239\191\189" end))
end

local function pad(text, width)
    local length = utf8.len(text) or #text
    if length >= width then
        return text
    end
    return text .. string.rep(" ", width - length)
end

local function vm_offset(im, vm)
    if has_mappings(im) then
        for _, m in ipairs(im.mappings) do
            if m[1] <= vm and vm < m[1] + m[2] then
                return m[3] + (vm - m[1])
            end
        end
        error(string.format("KeyError: 0x%x", vm))
    end
    for _, s in ipairs(im.segs) do
        if s[2] <= vm and vm < s[2] + s[3] then
            return s[4] + (vm - s[2])
        end
    end
    error(string.format("KeyError: 0x%x", vm))
end

function read(im, vm, n)
    return file_bytes(im, vm_offset(im, vm), n)
end

function u32(im, vm)
    return unpack_all("<I", file_bytes(im, vm_offset(im, vm), 4))
end

function cstr(im, vm)
    return decode(cstring_file(im, vm_offset(im, vm)))
end

function sect(im, seg, name)
    local found = im.sections[seg .. "/" .. name]
    if found then
        return found[1], found[2]
    end
    return nil
end

local function load_macho(im)
    local hdr
    if has_mappings(im) then
        hdr = read(im, im.base, 28)
    else
        hdr = file_bytes(im, 0, 28)
    end
    local magic, _, _, _, ncmds = unpack_all("<IIIIIII", hdr)
    assert(magic == 0xfeedface, string.format("0x%x", magic))
    im.segs, im.sections = {}, {}
    local p = im.base + 28
    for _ = 1, ncmds do
        local cmd, cmdsize, d
        if has_mappings(im) then
            cmd, cmdsize = unpack_all("<II", read(im, p, 8))
            d = read(im, p, cmdsize)
        else
            cmd, cmdsize = unpack_at(im, p, "<II")
            d = file_bytes(im, p, cmdsize)
        end
        if cmd == 0x1 then
            local segname = rstrip_nul(d:sub(9, 24))
            local vmaddr, vmsize, fileoff, _, _, _, nsects = unpack_all("<IIIIIIII", d:sub(25))
            im.segs[#im.segs + 1] = {segname, vmaddr, vmsize, fileoff}
            for i = 0, nsects - 1 do
                local so = 56 + i * 68
                local sectname = rstrip_nul(d:sub(so + 1, so + 16))
                local sg = rstrip_nul(d:sub(so + 17, so + 32))
                local saddr, ssize = unpack_all("<III", d:sub(so + 33))
                im.sections[sg .. "/" .. sectname] = {saddr, ssize}
            end
        end
        p = p + cmdsize
    end
end

function image(path, needle)
    local im = {handle = assert(io.open(path, "rb")), base = 0, imagepath = path}
    if file_bytes(im, 0, 8) == "dyld_v1 " then
        local mapping_offset, mapping_count, images_offset, images_count = unpack_at(im, 0x10, "<IIII")
        im.mappings = {}
        for i = 0, mapping_count - 1 do
            local addr, size, foff = unpack_at(im, mapping_offset + i * 32, "<QQQ")
            im.mappings[#im.mappings + 1] = {addr, size, foff}
        end
        im.images = {}
        for i = 0, images_count - 1 do
            local addr, _, _, pathoff = unpack_at(im, images_offset + i * 32, "<QQQI")
            im.images[#im.images + 1] = {addr, cstring_file(im, pathoff)}
        end
        local base
        for _, entry in ipairs(im.images) do
            if needle == nil then
                error("TypeError: 'in <string>' requires a string as the needle, not None")
            end
            if entry[2]:find(needle, 1, true) then
                base = entry[1]
                im.imagepath = entry[2]
                break
            end
        end
        if base == nil then
            error("KeyError: " .. needle)
        end
        im.base = base
    else
        im.mappings = nil
    end
    load_macho(im)
    return im
end

function class_ro(im, cls)
    local _, superclass, _, _, data = unpack_all("<IIIII", read(im, cls, 20))
    local isa = unpack_all("<I", read(im, cls, 4))
    return data & ~3, superclass, isa
end

function ro_fields(im, ro)
    local d = read(im, ro, 40)
    local flags, _, _, _, name = unpack_all("<IIIII", d)
    local methods_at, protocols, ivars_at, _, properties = unpack_all("<IIIII", d:sub(21))
    return {flags = flags, name = cstr(im, name), methods = methods_at,
        protocols = protocols, ivars = ivars_at, properties = properties}
end

function methods(im, listaddr)
    local out = {}
    if listaddr == 0 then
        return out
    end
    local entsize, count = unpack_all("<II", read(im, listaddr, 8))
    entsize = entsize & ~3
    for i = 0, count - 1 do
        local nm, types, imp = unpack_all("<III", read(im, listaddr + 8 + i * entsize, 12))
        out[#out + 1] = {cstr(im, nm), cstr(im, types), imp}
    end
    return out
end

function ivars(im, listaddr)
    local out = {}
    if listaddr == 0 then
        return out
    end
    local entsize, count = unpack_all("<II", read(im, listaddr, 8))
    for i = 0, count - 1 do
        local offp, nm, types = unpack_all("<IIIII", read(im, listaddr + 8 + i * entsize, 20))
        local at = offp ~= 0 and u32(im, offp) or -1
        out[#out + 1] = {cstr(im, nm), cstr(im, types), at}
    end
    return out
end

function classes(im)
    local out = {}
    local addr, size = sect(im, "__DATA", "__objc_classlist")
    if not addr then
        return out
    end
    for i = 0, size // 4 - 1 do
        local cls = u32(im, addr + i * 4)
        local ro, sup, isa = class_ro(im, cls)
        local f = ro_fields(im, ro)
        out[#out + 1] = {f.name, cls, sup, isa, ro}
    end
    return out
end

function dump(im, pattern)
    local listed = classes(im)
    table.sort(listed, function(a, b)
        for k = 1, 5 do
            if a[k] ~= b[k] then
                return a[k] < b[k]
            end
        end
        return false
    end)
    for _, entry in ipairs(listed) do
        local name, _, sup, isa, ro = table.unpack(entry)
        if not (pattern and pattern ~= "") or name:lower():find(pattern:lower(), 1, true) then
            local f = ro_fields(im, ro)
            local supname = "?"
            if sup ~= 0 then
                try { function()
                    supname = ro_fields(im, (class_ro(im, sup))).name
                end }
            end
            print(string.format("@interface %s : %s", name, supname))
            for _, ivar in ipairs(ivars(im, f.ivars)) do
                print(string.format("   ivar %s %s @%d", pad(ivar[1], 40), ivar[2], ivar[3]))
            end
            local meta = ro_fields(im, (class_ro(im, isa)))
            for _, m in ipairs(methods(im, meta.methods)) do
                print(string.format("   + %s %s 0x%x", pad(m[1], 60), pad(m[2], 20), m[3]))
            end
            for _, m in ipairs(methods(im, f.methods)) do
                print(string.format("   - %s %s 0x%x", pad(m[1], 60), pad(m[2], 20), m[3]))
            end
            print("@end")
        end
    end
end

function main(...)
    local args = {...}
    local needle = args[2]
    if needle == "-" then
        needle = nil
    end
    dump(image(args[1], needle), args[3])
end

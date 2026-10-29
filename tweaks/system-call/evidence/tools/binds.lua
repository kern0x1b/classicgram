local objc = import("objcdump", {rootdir = os.scriptdir()})

local BIND_OPCODE_MASK = 0xF0
local BIND_IMMEDIATE_MASK = 0x0F
local MASK32 = 0xffffffff

local function byte_at(im, p)
    local b = objc.file_bytes(im, p, 1):byte()
    assert(b, string.format("short read at %d", p))
    return b
end

local function uleb(im, p)
    local r, shift = 0, 0
    while true do
        local b = byte_at(im, p)
        p = p + 1
        r = r | ((b & 0x7f) << shift)
        if (b & 0x80) == 0 then
            break
        end
        shift = shift + 7
    end
    return r, p
end

local function sleb(im, p)
    local r, shift = 0, 0
    while true do
        local b = byte_at(im, p)
        p = p + 1
        r = r | ((b & 0x7f) << shift)
        shift = shift + 7
        if (b & 0x80) == 0 then
            if (b & 0x40) ~= 0 then
                r = r | -(1 << shift)
            end
            break
        end
    end
    return r, p
end

local function parse_stream(im, off, size, segs, out)
    local p, finish = off, off + size
    local segidx, segoff, sym = 0, 0, ""
    while p < finish do
        local b = byte_at(im, p)
        p = p + 1
        local op = b & BIND_OPCODE_MASK
        local imm = b & BIND_IMMEDIATE_MASK
        if op == 0x00 or op == 0x10 or op == 0x30 or op == 0x50 then
        elseif op == 0x20 then
            _, p = uleb(im, p)
        elseif op == 0x40 then
            local e = p
            while byte_at(im, e) ~= 0 do
                e = e + 1
            end
            sym = objc.file_bytes(im, p, e - p)
            p = e + 1
        elseif op == 0x60 then
            _, p = sleb(im, p)
        elseif op == 0x70 then
            segidx = imm
            segoff, p = uleb(im, p)
        elseif op == 0x80 then
            local d
            d, p = uleb(im, p)
            segoff = (segoff + d) & MASK32
        elseif op == 0x90 then
            out[(segs[segidx + 1][2] + segoff) & MASK32] = sym
            segoff = (segoff + 4) & MASK32
        elseif op == 0xA0 then
            out[(segs[segidx + 1][2] + segoff) & MASK32] = sym
            local d
            d, p = uleb(im, p)
            segoff = (segoff + 4 + d) & MASK32
        elseif op == 0xB0 then
            out[(segs[segidx + 1][2] + segoff) & MASK32] = sym
            segoff = (segoff + 4 + imm * 4) & MASK32
        elseif op == 0xC0 then
            local cnt, skip
            cnt, p = uleb(im, p)
            skip, p = uleb(im, p)
            for _ = 1, cnt do
                out[(segs[segidx + 1][2] + segoff) & MASK32] = sym
                segoff = (segoff + 4 + skip) & MASK32
            end
        else
            break
        end
    end
end

local function parse(im)
    local out = {}
    local _, _, _, _, ncmds = objc.unpack_at(im, 0, "<IIIIIII")
    local infos = {}
    local p = im.base + 28
    for _ = 1, ncmds do
        local cmd, cmdsize = objc.unpack_at(im, p, "<II")
        if cmd == 0x22 or cmd == 0x80000022 then
            local d = {objc.unpack_at(im, p + 8, "<IIIIIIIIII")}
            infos[#infos + 1] = {d[3], d[4]}
            infos[#infos + 1] = {d[7], d[8]}
            infos[#infos + 1] = {d[5], d[6]}
        end
        p = p + cmdsize
    end
    for _, info in ipairs(infos) do
        if info[2] ~= 0 then
            parse_stream(im, info[1], info[2], im.segs, out)
        end
    end
    return out
end

function main(...)
    local args = {...}
    local bound = parse(objc.image(args[1], nil))
    local needle = args[2]
    local keys = {}
    for addr in pairs(bound) do
        keys[#keys + 1] = addr
    end
    table.sort(keys)
    for _, addr in ipairs(keys) do
        if not (needle and needle ~= "" and not bound[addr]:find(needle, 1, true)) then
            print(string.format("%08x %s", addr, bound[addr]))
        end
    end
end

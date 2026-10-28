local LEN_BASE = {3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258}
local LEN_EXTRA = {0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0}
local DIST_BASE = {1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577}
local DIST_EXTRA = {0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13}
local ORDER = {16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15}

local function build(lengths, n)
    local count, offs, symbol = {}, {[1] = 0}, {}
    for len = 0, 15 do
        count[len] = 0
    end
    for s = 0, n - 1 do
        count[lengths[s]] = count[lengths[s]] + 1
    end
    for len = 1, 14 do
        offs[len + 1] = offs[len] + count[len]
    end
    for s = 0, n - 1 do
        local len = lengths[s]
        if len ~= 0 then
            symbol[offs[len]] = s
            offs[len] = offs[len] + 1
        end
    end
    return {count = count, symbol = symbol}
end

local FIXED_LIT, FIXED_DIST
do
    local lengths = {}
    for s = 0, 287 do
        lengths[s] = s < 144 and 8 or s < 256 and 9 or s < 280 and 7 or 8
    end
    local dist = {}
    for s = 0, 29 do
        dist[s] = 5
    end
    FIXED_LIT, FIXED_DIST = build(lengths, 288), build(dist, 30)
end

local function inflate(data, pos)
    local bitbuf, bitcnt = 0, 0
    local out, n = {}, 0

    local function bits(need)
        local val = bitbuf
        while bitcnt < need do
            local byte = string.byte(data, pos)
            if not byte then
                error("png: truncated zlib stream")
            end
            pos = pos + 1
            val = val | (byte << bitcnt)
            bitcnt = bitcnt + 8
        end
        bitbuf = val >> need
        bitcnt = bitcnt - need
        return val & ((1 << need) - 1)
    end

    local function decode(h)
        local code, first, index = 0, 0, 0
        for len = 1, 15 do
            code = code | bits(1)
            local count = h.count[len]
            if code - count < first then
                return h.symbol[index + code - first]
            end
            index = index + count
            first = (first + count) << 1
            code = code << 1
        end
        error("png: bad huffman code")
    end

    local function codes(lit, dist)
        while true do
            local sym = decode(lit)
            if sym < 256 then
                n = n + 1
                out[n] = sym
            elseif sym == 256 then
                return
            else
                sym = sym - 256
                local len = LEN_BASE[sym] + bits(LEN_EXTRA[sym])
                local ds = decode(dist) + 1
                local d = DIST_BASE[ds] + bits(DIST_EXTRA[ds])
                for _ = 1, len do
                    n = n + 1
                    out[n] = out[n - d]
                end
            end
        end
    end

    local function dynamic()
        local nlen = bits(5) + 257
        local ndist = bits(5) + 1
        local ncode = bits(4) + 4
        local cl = {}
        for s = 0, 18 do
            cl[s] = 0
        end
        for i = 1, ncode do
            cl[ORDER[i]] = bits(3)
        end
        local clh = build(cl, 19)
        local all, i = {}, 0
        while i < nlen + ndist do
            local sym = decode(clh)
            if sym < 16 then
                all[i] = sym
                i = i + 1
            else
                local v, rep = 0, 0
                if sym == 16 then
                    v, rep = all[i - 1], 3 + bits(2)
                elseif sym == 17 then
                    rep = 3 + bits(3)
                else
                    rep = 11 + bits(7)
                end
                for _ = 1, rep do
                    all[i] = v
                    i = i + 1
                end
            end
        end
        local ll, dl = {}, {}
        for s = 0, nlen - 1 do
            ll[s] = all[s]
        end
        for s = 0, ndist - 1 do
            dl[s] = all[nlen + s]
        end
        return build(ll, nlen), build(dl, ndist)
    end

    local function stored()
        bitbuf, bitcnt = 0, 0
        local len = string.byte(data, pos) | (string.byte(data, pos + 1) << 8)
        pos = pos + 4
        for k = pos, pos + len - 1 do
            n = n + 1
            out[n] = string.byte(data, k)
        end
        pos = pos + len
    end

    local last
    repeat
        last = bits(1)
        local kind = bits(2)
        if kind == 0 then
            stored()
        elseif kind == 1 then
            codes(FIXED_LIT, FIXED_DIST)
        elseif kind == 2 then
            codes(dynamic())
        else
            error("png: bad deflate block type")
        end
    until last == 1
    return out
end

local function paeth(a, b, c)
    local p = a + b - c
    local pa, pb, pc = math.abs(p - a), math.abs(p - b), math.abs(p - c)
    if pa <= pb and pa <= pc then
        return a
    elseif pb <= pc then
        return b
    end
    return c
end

function decode(path)
    local file = assert(io.open(path, "rb"))
    local data = file:read("a")
    file:close()
    if data:sub(1, 8) ~= "\137PNG\r\n\26\n" then
        error("png: not a PNG file: " .. path)
    end
    local pos, w, h, depth, color, interlace = 9, 0, 0, 0, 0, 0
    local idat = {}
    while pos + 8 <= #data do
        local len, kind = string.unpack(">I4c4", data, pos)
        local body = data:sub(pos + 8, pos + 7 + len)
        pos = pos + 12 + len
        if kind == "IHDR" then
            w, h = string.unpack(">I4I4", body)
            depth, color, _, _, interlace = string.byte(body, 9, 13)
        elseif kind == "IDAT" then
            idat[#idat + 1] = body
        elseif kind == "IEND" then
            break
        end
    end
    if depth ~= 8 or interlace ~= 0 or (color ~= 2 and color ~= 6) then
        error("png: only 8-bit RGB or RGBA, non-interlaced, is read: " .. path)
    end
    local bpp = color == 6 and 4 or 3
    local z = table.concat(idat)
    if (string.byte(z, 1) & 15) ~= 8 then
        error("png: not a zlib stream: " .. path)
    end
    local raw = inflate(z, 3)
    local stride = w * bpp
    local px, prev, p = {}, {}, 1
    for y = 0, h - 1 do
        local kind = raw[p]
        p = p + 1
        local cur = {}
        for i = 1, stride do
            local a = i > bpp and cur[i - bpp] or 0
            local b = prev[i] or 0
            local c = i > bpp and prev[i - bpp] or 0
            local x = raw[p]
            p = p + 1
            local v
            if kind == 0 then
                v = x
            elseif kind == 1 then
                v = x + a
            elseif kind == 2 then
                v = x + b
            elseif kind == 3 then
                v = x + (a + b) // 2
            elseif kind == 4 then
                v = x + paeth(a, b, c)
            else
                error("png: bad filter type " .. kind)
            end
            cur[i] = v & 255
        end
        local base = y * w
        for x = 0, w - 1 do
            local o = x * bpp + 1
            px[base + x] = (cur[o] << 16) | (cur[o + 1] << 8) | cur[o + 2]
        end
        prev = cur
    end
    return {w = w, h = h, px = px}
end

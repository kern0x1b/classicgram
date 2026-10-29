local objc = import("objcdump", {rootdir = os.scriptdir()})
local arm = import("armdis", {rootdir = os.scriptdir()})

local PC = 15
local CSTRING_SECTIONS = {
    {"__TEXT", "__cstring"}, {"__TEXT", "__const"}, {"__DATA", "__data"},
    {"__TEXT", "__ustring"}, {"__TEXT", "__objc_methname"},
}

local function find_cstring(im, needle)
    local hits = {}
    for _, s in ipairs(CSTRING_SECTIONS) do
        local addr, size = objc.sect(im, s[1], s[2])
        if addr then
            local blob = objc.read(im, addr, size)
            local i = blob:find(needle, 1, true)
            while i do
                hits[#hits + 1] = addr + i - 1
                i = blob:find(needle, i + 1, true)
            end
        end
    end
    return hits
end

local function cfstrings_for(im, straddr)
    local out = {}
    local addr, size = objc.sect(im, "__DATA", "__cfstring")
    for i = 0, (addr and size or 0) - 1, 16 do
        local sp
        try { function ()
            local _, _, pointer = string.unpack("<IIII", objc.read(im, addr + i, 16))
            sp = pointer
        end }
        if sp and straddr[sp] then
            out[#out + 1] = addr + i
        end
    end
    return out
end

local function method_index(im)
    local idx = {}
    for _, cls in ipairs(objc.classes(im)) do
        local name, _, _, isa, ro = table.unpack(cls)
        for _, m in ipairs(objc.methods(im, objc.ro_fields(im, ro).methods)) do
            idx[#idx + 1] = {m[3] & ~1, "-[" .. name .. " " .. m[1] .. "]"}
        end
        try { function ()
            local meta = objc.ro_fields(im, (objc.class_ro(im, isa)))
            for _, m in ipairs(objc.methods(im, meta.methods)) do
                idx[#idx + 1] = {m[3] & ~1, "+[" .. name .. " " .. m[1] .. "]"}
            end
        end }
    end
    table.sort(idx, function (a, b)
        if a[1] ~= b[1] then
            return a[1] < b[1]
        end
        return a[2] < b[2]
    end)
    return idx
end

local function owner(idx, addr)
    local lo, hi, found = 1, #idx, 0
    while lo <= hi do
        local mid = (lo + hi) // 2
        if idx[mid][1] <= addr then
            found = mid
            lo = mid + 1
        else
            hi = mid - 1
        end
    end
    return found == 0 and "?" or idx[found][2]
end

local function scan(im, targets)
    local idx = method_index(im)
    local hits, regs = {}, {}
    local function hit(a, v)
        hits[#hits + 1] = {owner(idx, a), string.format("%08x", a), string.format("%08x", v)}
    end
    local addr, size = objc.sect(im, "__TEXT", "__text")
    arm.for_each_insn(im, addr, size, function (a, mn, ops)
        local ins = arm.decode_insn(mn, ops) or {}
        if ins.kind == "movw" then
            regs[ins.rd] = ins.value & 0xffff
        elseif ins.kind == "movt" then
            regs[ins.rd] = ((regs[ins.rd] or 0) & 0xffff) | ((ins.value & 0xffff) << 16)
        elseif ins.kind == "addpc" and regs[ins.rd] then
            local v = (regs[ins.rd] + a + 4) & 0xffffffff
            regs[ins.rd] = v
            if targets[v] then
                hit(a, v)
            end
        elseif ins.kind == "ldr" and ins.base == PC then
            local v = ((a + 4) & ~3) + ins.disp
            try { function ()
                local val = objc.u32(im, v)
                regs[ins.rd] = val
                if targets[val] then
                    hit(a, val)
                end
            end }
        end
        return false
    end)
    table.sort(hits, function (x, y)
        for k = 1, 3 do
            if x[k] ~= y[k] then
                return x[k] < y[k]
            end
        end
        return false
    end)
    return hits
end

local function hex_list(values)
    local out = {}
    for _, v in ipairs(values) do
        out[#out + 1] = string.format("'0x%x'", v)
    end
    return "[" .. table.concat(out, ", ") .. "]"
end

function main(...)
    local args = {...}
    local im = objc.image(args[1], nil)
    local needle = args[2]
    local straddr, targets = {}, {}
    local cstrings = find_cstring(im, needle)
    for _, a in ipairs(cstrings) do
        straddr[a] = true
        targets[a] = true
    end
    local cfs = cfstrings_for(im, straddr)
    for _, a in ipairs(cfs) do
        targets[a] = true
    end
    table.sort(cstrings)
    table.sort(cfs)
    print(string.format("cstring at %s cfstring at %s", hex_list(cstrings), hex_list(cfs)))
    for _, h in ipairs(scan(im, targets)) do
        print(string.format("('%s', '%s', '%s')", h[1], h[2], h[3]))
    end
end

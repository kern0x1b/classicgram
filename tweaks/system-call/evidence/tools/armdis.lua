import("core.base.json")
local objc = import("objcdump", {rootdir = os.scriptdir()})

local TRIPLE = "--triple=thumbv7-apple-ios6.0"
local PC = 15
local REG_NAMES = {sp = 13, ip = 12, fp = 11, sl = 10, sb = 9, lr = 14, pc = 15}
local syms = {}

local function reg(name)
    local n = name and name:match("^r(%d+)$")
    return n and tonumber(n) or REG_NAMES[name or ""]
end

local function imm(text)
    local s = text:gsub("^#", "")
    local neg = s:sub(1, 1) == "-"
    local v = tonumber(neg and s:sub(2) or s)
    return v and (neg and -v or v)
end

local function fetch(im, addr, n)
    return im.mappings and objc.read(im, addr, n) or objc.file_bytes(im, addr, n)
end

local function fields(bytes, fmt)
    local out = {string.unpack(fmt, bytes)}
    out[#out] = nil
    return table.unpack(out)
end

local function load_symtab(im)
    local _, _, _, _, ncmds = fields(fetch(im, im.base, 28), "<IIIIIII")
    local p = im.base + 28
    for _ = 1, ncmds do
        local cmd, cmdsize = fields(fetch(im, p, 8), "<II")
        if cmd == 0x2 then
            local symoff, nsyms, stroff, strsize = fields(fetch(im, p + 8, 16), "<IIII")
            local strtab = objc.file_bytes(im, stroff, strsize)
            for i = 0, nsyms - 1 do
                local entry = objc.file_bytes(im, symoff + i * 12, 12)
                if #entry < 12 then
                    break
                end
                local n_strx, _, _, _, n_value = string.unpack("<IBBHI", entry)
                if n_value ~= 0 then
                    local key = n_value & ~1
                    syms[key] = syms[key] or strtab:match("^[^\0]*", n_strx + 1)
                end
            end
        end
        p = p + cmdsize
    end
end

local function in_section(im, seg, name, v)
    local addr, size = objc.sect(im, seg, name)
    return addr ~= nil and addr <= v and v < addr + size
end

local function class_name(im, cls)
    local name
    try { function () name = objc.ro_fields(im, (objc.class_ro(im, cls))).name end }
    return name
end

local function resolve_literal(im, v)
    local tags = {}
    if in_section(im, "__DATA", "__objc_selrefs", v) then
        tags[#tags + 1] = "sel:" .. objc.cstr(im, objc.u32(im, v))
    end
    if in_section(im, "__DATA", "__objc_classrefs", v) then
        local cls = objc.u32(im, v)
        local name = class_name(im, cls)
        tags[#tags + 1] = name and "class:" .. name or string.format("classref@%x", cls)
    end
    if in_section(im, "__DATA", "__objc_superrefs", v) then
        local name = class_name(im, objc.u32(im, v))
        if name then
            tags[#tags + 1] = "super:" .. name
        end
    end
    if in_section(im, "__DATA", "__cfstring", v) then
        local text
        try { function () local _, _, sp = string.unpack("<IIII", objc.read(im, v, 16)); text = objc.cstr(im, sp) end }
        if text then
            tags[#tags + 1] = '@"' .. text .. '"'
        end
    end
    if in_section(im, "__TEXT", "__cstring", v) then
        tags[#tags + 1] = '"' .. objc.cstr(im, v) .. '"'
    end
    if syms[v] then
        tags[#tags + 1] = syms[v]
    end
    if syms[v & ~1] then
        tags[#tags + 1] = syms[v & ~1]
    end
    return table.concat(tags, " ; ")
end

local function llvm_objdump()
    local json_file = path.join(os.scriptdir(), "..", "..", "..", "..", "build", "compile-commands.json")
    if not os.isfile(json_file) then
        raise("%s", "compile-commands.json not found at " .. json_file)
    end
    local entries = json.decode(io.readfile(json_file))
    local clang = entries[1].arguments[1]
    local tool = path.join(path.directory(clang), "llvm-objdump")
    if os.isfile(tool) then
        return tool
    end
    local found = os.files(path.join(path.directory(path.directory(path.directory(path.directory(clang)))), "*", "*", "bin", "llvm-objdump"))
    table.sort(found)
    if #found == 0 then
        raise("%s", "llvm-objdump not found beside " .. clang .. " or in any other package of its llvm version")
    end
    return found[1]
end

local function write_object(file, addr, bytes)
    local data = string.pack("<I4I4I4I4I4I4I4", 0xfeedface, 12, 9, 1, 1, 124, 0)
        .. string.pack("<I4I4c16I4I4I4I4I4I4I4I4", 1, 124, "", addr, #bytes, 152, #bytes, 7, 7, 1, 0)
        .. string.pack("<c16c16I4I4I4I4I4I4I4I4I4", "__text", "__TEXT", addr, #bytes, 152, 1, 0, 0, 0x80000400, 0, 0)
        .. bytes
    local handle = assert(io.open(file, "wb"))
    handle:write(data)
    handle:close()
end

function for_each_insn(im, addr, size, visit)
    local file = os.tmpfile()
    write_object(file, addr, objc.read(im, addr, size))
    local out = os.iorunv(llvm_objdump(), {"-d", TRIPLE, file})
    os.rm(file)
    for line in out:gmatch("[^\n]+") do
        local a, rest = line:match("^%s*(%x+):%s+[%x ]+\t(.*)$")
        if a then
            local mn, ops = rest:gsub("%s+@.*$", ""):match("^([^\t]*)\t?(.*)$")
            if visit(tonumber(a, 16), mn, (ops:gsub("%s*<[^>]*>$", ""))) then
                break
            end
        end
    end
end

function decode_insn(mn, ops)
    local name, text = ops:match("^(%w+), (#%S+)$")
    if reg(name) and imm(text or "") and mn:find("^mov[wt]") then
        return {kind = mn:find("^movw") and "movw" or "movt", rd = reg(name), value = imm(text)}
    end
    name = ops:match("^(%w+), .*pc$")
    if reg(name) and mn == "add" then
        return {kind = "addpc", rd = reg(name)}
    end
    local dst, base, rest = ops:match("^(%w+), %[(%w+)([^%]]*)%]!?$")
    if reg(dst) and mn:find("^ldr") then
        local disp = rest:match("^, (#%S+)$")
        return {kind = "ldr", rd = reg(dst), base = reg(base), disp = disp and imm(disp) or 0}
    end
    local src
    dst, src = ops:match("^(%w+), (%w+)$")
    if reg(dst) and reg(src) and (mn == "mov" or mn == "movs") then
        return {kind = "mov", rd = reg(dst), rn = reg(src)}
    end
    local target = mn:find("^blx?$") and ops:match("^0x(%x+)")
    if target then
        return {kind = "call", target = tonumber(target, 16)}
    end
    return nil
end

local function disas(im, start, count)
    local regs = {}
    for_each_insn(im, start & ~1, count * 4, function (a, mn, ops)
        if mn == "<unknown>" or mn:find("^%.") then
            return true
        end
        local note = ""
        local ins = decode_insn(mn, ops) or {}
        if ins.kind == "movw" then
            regs[ins.rd] = ins.value & 0xffff
        elseif ins.kind == "movt" then
            regs[ins.rd] = ((regs[ins.rd] or 0) & 0xffff) | ((ins.value & 0xffff) << 16)
        elseif ins.kind == "addpc" and regs[ins.rd] then
            regs[ins.rd] = (regs[ins.rd] + a + 4) & 0xffffffff
            note = string.format("ptr %08x %s", regs[ins.rd], resolve_literal(im, regs[ins.rd]))
        elseif ins.kind == "ldr" and ins.base == PC then
            local v = ((a + 4) & ~3) + ins.disp
            try { function ()
                local val = objc.u32(im, v)
                regs[ins.rd] = val
                note = string.format("lit %08x %s", val, resolve_literal(im, val))
            end }
        elseif ins.kind == "ldr" and regs[ins.base] then
            local v = regs[ins.base] + ins.disp
            try { function ()
                local val = objc.u32(im, v)
                note = string.format("= %08x %s", val, resolve_literal(im, v))
                regs[ins.rd] = val
            end, catch { function () regs[ins.rd] = nil end } }
        elseif ins.kind == "ldr" then
            regs[ins.rd] = nil
        elseif ins.kind == "mov" then
            regs[ins.rd] = regs[ins.rn]
        elseif ins.kind == "call" then
            local t = ins.target
            local nm = syms[t & ~1]
            if not nm or nm == "" then
                nm = syms[t] or ""
            end
            local sel = regs[1]
            local extra = ""
            if nm:find("msgSend", 1, true) and sel and sel ~= 0 then
                extra = string.format("  [-> %s]", resolve_literal(im, sel))
            end
            note = string.format("call %08x %s%s", t, nm, extra)
        end
        local line = string.format("%08x  %-8s %s", a, mn, ops)
        if note ~= "" then
            line = line .. "    ; " .. note
        end
        print(line)
        return (mn == "pop" and ops:find("pc", 1, true) ~= nil) or (mn == "bx" and ops:find("lr", 1, true) ~= nil)
    end)
end

function main(...)
    local args = {...}
    local needle = args[2]
    if needle == "-" then
        needle = nil
    end
    local im = objc.image(args[1], needle)
    load_symtab(im)
    disas(im, tonumber((args[3]:gsub("^0[xX]", "")), 16), tonumber(args[4] or "400"))
end

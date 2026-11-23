local ARCH = "armv7"

local function parse_frame(text)
    local hash = text:match("^.*()#")
    if not hash then
        return nil
    end
    local head = text:sub(1, hash - 1)
    local tail = text:sub(hash + 1)
    local addrHex, baseHex = tail:match("^0x(%x+)@0x(%x+)$")
    if not addrHex or not baseHex then
        return nil
    end
    local image, symbol = head:match("^([^`]+)`(.*)$")
    if not image then
        return nil
    end
    return {
        raw = text,
        image = image,
        symbol = symbol,
        addr = tonumber(addrHex, 16),
        base = tonumber(baseHex, 16)
    }
end

local function parse_stack(line)
    local body = line:match("PERF stack | (.*)$")
    if not body then
        return nil
    end
    local frames = {}
    for text in (body .. " < "):gmatch("(.-) < ") do
        local frame = parse_frame(text)
        if frame then
            frames[#frames + 1] = frame
        end
    end
    if #frames == 0 then
        return nil
    end
    return frames
end

local function hex(value)
    return string.format("0x%08x", value)
end

local function self_test()
    local fixture = "PERF stack | Telegram`TGViewsEyeImage#0x00123abc@0x00040000 < libsystem_kernel.dylib`mach_msg_trap#0x3a123456@0x3a100000"
    local frames = parse_stack(fixture)
    assert(frames and #frames == 2, "parse_stack found " .. tostring(frames and #frames))
    assert(frames[1].image == "Telegram", "image 1")
    assert(frames[1].symbol == "TGViewsEyeImage", "symbol 1")
    assert(frames[1].addr == 0x123abc, "addr 1 " .. hex(frames[1].addr))
    assert(frames[1].base == 0x40000, "base 1 " .. hex(frames[1].base))
    assert(frames[2].image == "libsystem_kernel.dylib", "image 2")
    assert(frames[2].symbol == "mach_msg_trap", "symbol 2")
    assert(frames[2].addr == 0x3a123456, "addr 2 " .. hex(frames[2].addr))
    assert(frames[2].base == 0x3a100000, "base 2 " .. hex(frames[2].base))
    local legacy = parse_stack("PERF stack | Telegram`TGRenderImage < libsystem`mach_msg")
    assert(legacy == nil, "legacy line must not produce frames")
    local bad = parse_frame("Telegram`foo#nothex@0x40000")
    assert(bad == nil, "bad hex must be rejected")
    print("symbolicate_stacks: self-test passed")
end

local function capture(argv)
    if os.iorunv then
        local out = os.iorunv(argv[1], {table.unpack(argv, 2)})
        return out
    end
    return nil
end

local function symbolicate(logPath, binary)
    local file, err = io.open(logPath, "r")
    if not file then
        io.stderr:write("cannot open " .. logPath .. ": " .. tostring(err) .. "\n")
        return 1
    end
    local binaryBase = binary:match("([^/]+)$")
    local printed = 0
    for line in file:lines() do
        local frames = parse_stack(line)
        if frames then
            local groups = {}
            for index, frame in ipairs(frames) do
                if frame.image == binaryBase and frame.base ~= 0 then
                    local group = groups[frame.base]
                    if not group then
                        group = {base = frame.base, positions = {}, addrs = {}}
                        groups[frame.base] = group
                    end
                    group.positions[#group.positions + 1] = index
                    group.addrs[#group.addrs + 1] = hex(frame.addr)
                end
            end
            local resolved = {}
            for _, group in pairs(groups) do
                local argv = {"atos", "-arch", ARCH, "-o", binary, "-l", hex(group.base)}
                for _, addr in ipairs(group.addrs) do
                    argv[#argv + 1] = addr
                end
                local output = capture(argv)
                local cursor = 1
                if output then
                    for name in output:gmatch("[^\r\n]+") do
                        resolved[group.positions[cursor]] = name
                        cursor = cursor + 1
                        if cursor > #group.positions then
                            break
                        end
                    end
                end
            end
            local parts = {}
            for index, frame in ipairs(frames) do
                parts[#parts + 1] = resolved[index] or (frame.image .. "`" .. frame.symbol)
            end
            print(table.concat(parts, "\n    "))
            printed = printed + 1
        end
    end
    file:close()
    if printed == 0 then
        io.stderr:write("no PERF stack lines in " .. logPath .. "\n")
        return 1
    end
    return 0
end

function main(...)
    local args = {...}
    if args[1] == "--self-test" then
        self_test()
        os.exit(0)
    end
    if #args ~= 2 then
        print("usage: symbolicate_stacks.lua <log.txt> <Telegram binary with symbols>")
        print("       symbolicate_stacks.lua --self-test")
        os.exit(2)
    end
    os.exit(symbolicate(args[1], args[2]))
end

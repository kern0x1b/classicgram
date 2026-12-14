local THRESHOLD_KB = 1024

local function parse(listing)
    local available
    for line in tostring(listing):gmatch("[^\r\n]+") do
        local fields = {}
        for field in line:gmatch("%S+") do
            fields[#fields + 1] = field
        end
        if #fields == 6 and fields[6] == "/" then
            available = tonumber(fields[4])
        end
    end
    if not available then
        raise("cannot read free space on / from df -k /: %s", tostring(listing))
    end
    return available
end

function measure(settings, device)
    return parse(device.run(settings, "df -k /", {capture = true}))
end

function describe(before_kb, after_kb)
    return string.format("/ free before: %d KB, after: %d KB, change: %+d KB", before_kb, after_kb, after_kb - before_kb)
end

function check(before_kb, after_kb, threshold_kb)
    local limit = threshold_kb or THRESHOLD_KB
    local lost = before_kb - after_kb
    if lost > limit then
        return string.format("/ lost %d KB in this install (%d KB free before, %d KB after), more than the %d KB it may cost; a heavy file has gone to the system partition, see the Installing section of the README",
            lost, before_kb, after_kb, limit)
    end
    return nil
end

-- Free space on the system partition `/`, read through the phone's `df -k /` before and after every install or swap.
--
-- Only what must be on `/` stays there: the bundle's link or plist under /Applications, the LaunchDaemons plist, the
-- MobileSubstrate filter, and the packages' small control files. Together that is around 10 KB. The heavy files (the
-- app executable, libtdjson, libTGCallsEngine, the daemon binary) go to the data partition under revenant's path
-- (revenant #276). So an install should cost `/` almost nothing.
--
-- THRESHOLD_KB is how much `/` may lose in one install or swap before it counts as a failure: 1 MB. That is about a
-- hundred times the roughly 10 KB that must stay on `/`, so a plist rewritten in place or a new link never trips it.
-- It is far below the 15 to 35 MB that the executable or libtdjson would cost on `/`, so an install that puts one of
-- them there fails at once. The number is the policy: change it here, with the reason, not at the call site.
local THRESHOLD_KB = 1024

-- Reads the free kilobytes on `/` from `df -k /` output. The mount row is the last one, and its Available column is the
-- fourth field of six (Filesystem, 1024-blocks, Used, Available, Capacity, Mounted on). Raises when no such row is there.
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

-- Reads the free space on the phone now.
function measure(settings, device)
    return parse(device.run(settings, "df -k /", {capture = true}))
end

-- A line for the log: the free space before and after, and the change.
function describe(before_kb, after_kb)
    return string.format("/ free before: %d KB, after: %d KB, change: %+d KB", before_kb, after_kb, after_kb - before_kb)
end

-- nil when `/` lost no more than THRESHOLD_KB, otherwise the message that refuses the install. A gain is never a loss.
function check(before_kb, after_kb, threshold_kb)
    local limit = threshold_kb or THRESHOLD_KB
    local lost = before_kb - after_kb
    if lost > limit then
        return string.format("/ lost %d KB in this install (%d KB free before, %d KB after), more than the %d KB it may cost; a heavy file has gone to the system partition, see the Installing section of the README",
            lost, before_kb, after_kb, limit)
    end
    return nil
end

-- The module is loaded by swap_app_files.lua, which calls measure, describe and check. Nothing here runs on its own.

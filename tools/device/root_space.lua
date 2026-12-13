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

local SAMPLE = [[
Filesystem    1024-blocks      Used Available Capacity  Mounted on
/dev/disk0s1s1    2097152    1800000    297152    86%    /
]]

function self_test()
    local failures = 0
    local function expect(ok, text)
        if not ok then
            failures = failures + 1
            print("root-space self-test: " .. text)
        end
    end
    expect(parse(SAMPLE) == 297152, "the Available column of the mount row is read")
    expect(parse("Filesystem 1024-blocks Used Available Capacity Mounted on\n/dev/x 1 1 1 1% /var\n/dev/y 1 1 9 1% /\n") == 9,
        "the row mounted on / is chosen, not the row for another mount")
    local refused = false
    try {
        function () parse("not a listing\n") end,
        catch { function () refused = true end }
    }
    expect(refused, "a listing without a mount row on / must be refused")
    expect(check(1000, 1000) == nil, "no change is allowed")
    expect(check(1000, 1500) == nil, "a gain is allowed")
    expect(check(1000, 1000 - THRESHOLD_KB) == nil, "losing exactly the threshold is allowed")
    expect(check(1000, 1000 - THRESHOLD_KB - 1) ~= nil, "losing one KB more than the threshold must be refused")
    expect(check(20000, 5000, 100) ~= nil, "a custom threshold is honoured")
    expect(check(20000, 19950, 100) == nil, "a loss under a custom threshold is allowed")
    expect(describe(1000, 900) == "/ free before: 1000 KB, after: 900 KB, change: -100 KB", "the log line carries both numbers and the change")
    if failures > 0 then
        print(string.format("root-space self-test: %d failure(s)", failures))
        os.exit(1)
    end
    print("root-space self-test passed")
end

function main(...)
    if (...) == "--self-test" then
        self_test()
        os.exit(0)
    end
    raise("root_space is a module: swap_app_files.lua calls measure, describe and check; run it with --self-test")
end

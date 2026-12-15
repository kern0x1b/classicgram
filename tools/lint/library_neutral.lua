local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local mechanism = import("tools.uigen", {rootdir = ROOT}).neutral()

local RULES = {
    prefixes = {"TG", "TD"},
    words = {"telegram", "tdjson", "tdlib", "classicgram"},
    app_prefix = "TG",
}

function self_test()
    if mechanism.self_test() > 0 then
        raise("%s", "library neutral lint self-test failed")
    end
end

function main(args)
    local found = mechanism.scan(path.join(ROOT, "library"), path.join(ROOT, "src"), RULES)
    for _, offence in ipairs(found) do
        io.write(offence .. "\n")
    end
    if #found > 0 then
        return 1
    end
    return 0
end

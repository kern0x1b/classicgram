import("core.base.json")
import("regex", {rootdir = path.join(os.scriptdir(), "..", "..", "tools", "lint")})

local FORBIDDEN = {
    {[==[\bkillall\s+(-9\s+)?(SpringBoard|backboardd|lockdownd|launchd|mediaserverd|cfprefsd)\b]==],
     "killing a system daemon is a respring in all but name and forces the user to retype their passcode"},
    {[==[\buicache\b]==], "uicache resprings the device"},
    {[==[\brm\s+(-[a-zA-Z]*\s+)*/Applications/Telegram\.app(/)?(\s|$)]==],
     "deleting the bundle unregisters the app with SpringBoard; replace the binary only"},
    {[==[\bkillall\s+-9\s+Telegram\b]==],
     "a hard kill mid-binlog-write can log the user out; send SIGTERM, sleep, then escalate only if it is still alive"},
    {[==[telegramdev://(send|call)\b]==], "outward actions on the user's real account are forbidden"},
}

local REFUSED = {
    "killall SpringBoard",
    "killall -9 backboardd",
    "uicache -a",
    "rm -rf /Applications/Telegram.app",
    "rm -f /Applications/Telegram.app/",
    "killall -9 Telegram",
    "open telegramdev://send?text=hi",
    "open telegramdev://call?user=1",
}

local ALLOWED = {
    "",
    "git status",
    "killall Telegram",
    "killall -9 SpringBoardX",
    "rm -rf /Applications/Telegram.app.bak",
    "open telegramdev://open",
    "xmake build -P .",
}

local function refusal(command)
    for _, rule in ipairs(FORBIDDEN) do
        if regex.search(rule[1], command, "") then
            return rule[2]
        end
    end
    return nil
end

local function self_test()
    local failures = 0
    for _, command in ipairs(REFUSED) do
        if not refusal(command) then
            failures = failures + 1
            print("guard-device self-test: expected a refusal for: " .. command)
        end
    end
    for _, command in ipairs(ALLOWED) do
        if refusal(command) then
            failures = failures + 1
            print("guard-device self-test: expected an allowance for: " .. command)
        end
    end
    if failures > 0 then
        print(string.format("guard-device self-test: %d failure(s)", failures))
        return 1
    end
    print(string.format("guard-device self-test passed: %d refused, %d allowed", #REFUSED, #ALLOWED))
    return 0
end

function main(...)
    if ... == "--self-test" then
        os.exit(self_test())
    end
    local payload
    try { function()
        payload = json.decode(io.stdin:read("a"))
    end }
    if type(payload) ~= "table" or type(payload.tool_input) ~= "table" then
        os.exit(0)
    end
    local command = payload.tool_input.command
    if type(command) ~= "string" or command == "" then
        os.exit(0)
    end
    local reason, checked = nil, false
    try { function()
        reason = refusal(command)
        checked = true
    end }
    if not checked then
        io.stderr:write("Blocked by .claude/hooks/guard-device.lua: the command could not be checked\n")
        os.exit(2)
    end
    if reason then
        io.stderr:write("Blocked by .claude/hooks/guard-device.lua: " .. reason .. "\n")
        os.exit(2)
    end
    os.exit(0)
end

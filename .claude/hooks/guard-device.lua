import("core.base.json")
import("regex", {rootdir = path.join(os.scriptdir(), "..", "..", "tools", "lint")})

local FORBIDDEN = {
    {[==[\bkillall\s+(-9\s+)?(SpringBoard|backboardd|lockdownd|launchd|mediaserverd|cfprefsd)\b]==],
     "killing a system daemon is a respring in all but name and forces the user to retype their passcode"},
    -- Only where the word runs as a command: at the start, after a separator or an opening quote, or after sudo. The
    -- word inside a commit message, a grep pattern or a PR body runs nothing.
    {[==[(^|[;&|(`'"]|\$\()\s*(sudo\s+)?uicache\b]==], "uicache resprings the device"},
    -- A recursive rm, or any rm of a path inside the bundle, deletes the bundle. A plain rm of the path itself cannot
    -- remove a directory, only the symlink the data-partition layout puts at /Applications/Telegram.app, so it is allowed.
    {[==[\brm\s+(--?[a-zA-Z-]+\s+)*(-[a-zA-Z]*[rR][a-zA-Z]*|--recursive)\s+(--?[a-zA-Z-]+\s+)*/Applications/Telegram\.app(/|[\s;&|"']|$)]==],
     "deleting the bundle unregisters the app with SpringBoard; replace the binary only"},
    {[==[\brm\s+(--?[a-zA-Z-]+\s+)*/Applications/Telegram\.app/]==],
     "deleting the bundle unregisters the app with SpringBoard; replace the binary only"},
    {[==[\bkillall\s+-9\s+Telegram\b]==],
     "a hard kill mid-binlog-write can log the user out; send SIGTERM, sleep, then escalate only if it is still alive"},
    {[==[telegramdev://(send|call)\b]==], "outward actions on the user's real account are forbidden"},
}

local REFUSED = {
    "killall SpringBoard",
    "killall -9 backboardd",
    "uicache -a",
    "ssh root@127.0.0.1 'uicache'",
    "ls; uicache",
    "sudo uicache",
    "rm -rf /Applications/Telegram.app",
    "rm -f /Applications/Telegram.app/",
    "rm -R /Applications/Telegram.app",
    "rm -f -r /Applications/Telegram.app",
    "rm --recursive /Applications/Telegram.app",
    "rm -fr /Applications/Telegram.app; ls",
    "rm /Applications/Telegram.app/Telegram",
    "rm -f /Applications/Telegram.app/*",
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
    "rm /Applications/Telegram.app",
    "rm -f /Applications/Telegram.app && ls",
    "open telegramdev://open",
    "git commit -m 'a package runs its own uicache in postinst'",
    "grep -n uicache SKILL.md",
    "xmake build -P .",
}

local INPUT_REFUSED = {
    "",
    "not json",
    "[]",
    '{"tool_input":{}}',
}

local INPUT_ALLOWED = {
    '{"tool_input":{"command":"git status"}}',
}

local UNREADABLE = "the hook input could not be read as a Bash command"

local function refusal(command)
    for _, rule in ipairs(FORBIDDEN) do
        if regex.search(rule[1], command, "") then
            return rule[2]
        end
    end
    return nil
end

local function decide(text)
    local payload
    try { function()
        payload = json.decode(text)
    end }
    if type(payload) ~= "table" or type(payload.tool_input) ~= "table" or type(payload.tool_input.command) ~= "string" then
        return UNREADABLE
    end
    local command = payload.tool_input.command
    if command == "" then
        return nil
    end
    local reason, checked = nil, false
    try { function()
        reason = refusal(command)
        checked = true
    end }
    if not checked then
        return "the command could not be checked"
    end
    return reason
end

local function self_test()
    local failures = 0
    local function expect(text, refused)
        if (decide(text) ~= nil) ~= refused then
            failures = failures + 1
            print("guard-device self-test: expected " .. (refused and "a refusal" or "an allowance") .. " for: " .. text)
        end
    end
    for _, command in ipairs(REFUSED) do
        expect(string.format('{"tool_input":{"command":%s}}', json.encode(command)), true)
    end
    for _, command in ipairs(ALLOWED) do
        expect(string.format('{"tool_input":{"command":%s}}', json.encode(command)), false)
    end
    for _, text in ipairs(INPUT_REFUSED) do
        expect(text, true)
    end
    for _, text in ipairs(INPUT_ALLOWED) do
        expect(text, false)
    end
    if failures > 0 then
        print(string.format("guard-device self-test: %d failure(s)", failures))
        return 1
    end
    print(string.format("guard-device self-test passed: %d refused, %d allowed",
        #REFUSED + #INPUT_REFUSED, #ALLOWED + #INPUT_ALLOWED))
    return 0
end

function main(...)
    if ... == "--self-test" then
        os.exit(self_test())
    end
    local reason = decide(io.stdin:read("a"))
    if reason then
        io.stderr:write("Blocked by .claude/hooks/guard-device.lua: " .. reason .. "\n")
        os.exit(2)
    end
    os.exit(0)
end

local USAGE = [==[usage: xmake lua tools/device/drive.lua <command> [out.png]
commands understood by sbdriver:
  full                    unlock the device (passcode from $TG_DEVICE_PASSCODE) and reveal the home screen
  tap X Y                 tap a UIControl at point X,Y (buttons, alert buttons, switches)
  passcode NNNN           attemptDeviceUnlockWithPassword:lockViewOwner:
  finish                  full controller-level unlock sequence (diagnostic)
notes:
  - coordinates are POINTS. On a non-retina device points == screenshot pixels; on retina, pixels / 2.
  - first run in a session pushes the dylib; each call copies it to a unique path so the
    constructor re-fires (dlopen of the same path would not re-run it).
environment: TG_DEVICE (or IP) and TG_DEVICE_PASSWORD are required; TG_DEVICE_PORT is the SSH port, 22 when unset
  (the USB tunnel's port, e.g. 2222, with TG_DEVICE=127.0.0.1)]==]

local SSH_OPTIONS = {"-o", "HostKeyAlgorithms=+ssh-rsa", "-o", "PubkeyAcceptedKeyTypes=+ssh-rsa",
    "-o", "StrictHostKeyChecking=no", "-o", "UserKnownHostsFile=/dev/null",
    "-o", "PreferredAuthentications=password,keyboard-interactive", "-o", "NumberOfPasswordPrompts=1",
    "-o", "Port=" .. (os.getenv("TG_DEVICE_PORT") or "22")}

local function find_file(dir, name)
    for _, file in ipairs(os.files(path.join(dir, "*"))) do
        if path.filename(file) == name then
            return file
        end
    end
    for _, sub in ipairs(os.dirs(path.join(dir, "*"))) do
        local found = find_file(sub, name)
        if found then
            return found
        end
    end
    return nil
end

local function quiet(program, args, envs)
    try { function() os.runv(program, args, {stdout = os.nuldev(), stderr = os.nuldev(), envs = envs}) end }
end

function main(...)
    local args = {...}
    local command = args[1]
    if not command then
        print(USAGE)
        os.exit(2)
    end
    local out_name = args[2] or "shot.png"
    local ip = os.getenv("IP") or os.getenv("TG_DEVICE")
    if not ip or ip == "" then
        io.stderr:write("drive: set TG_DEVICE\n")
        os.exit(1)
    end
    local password = os.getenv("TG_DEVICE_PASSWORD")
    if not password or password == "" then
        io.stderr:write("drive: set TG_DEVICE_PASSWORD\n")
        os.exit(1)
    end
    local here = path.absolute(os.scriptdir())
    local root = path.join(here, "..", "..")
    local host = "root@" .. ip

    -- ssh reads the password through SSH_ASKPASS, as revenant's device tool does: no sshpass and no
    -- password on the command line. The script holds no secret; it prints the variable it is given.
    local askpass_dir = path.join(os.tmpdir(), string.format("tgdrive_%d_%d", os.time(), math.random(0, 32767)))
    os.mkdir(askpass_dir)
    local askpass = path.join(askpass_dir, "askpass")
    io.writefile(askpass, "#!/bin/sh\nprintf '%s\\n' \"$TG_DEVICE_SECRET\"\n")
    os.chmod(askpass, "700")
    local ssh_env = {SSH_ASKPASS = askpass, SSH_ASKPASS_REQUIRE = "force", TG_DEVICE_SECRET = password}

    local built = false
    try { function()
        os.runv(os.programfile(), {"build", "-P", root, "-y", "sbdriver"}, {stdout = os.nuldev(), stderr = os.nuldev()})
        built = true
    end }
    if not built then
        print("drive: xmake build sbdriver failed")
        os.exit(1)
    end

    local dylib = find_file(path.join(root, "build", "iphoneos", "armv7"), "sbdriver.dylib")
    if dylib then
        quiet("scp", table.join(SSH_OPTIONS, {dylib, host .. ":/tmp/sbdriver.dylib"}), ssh_env)
    end

    local listing = ""
    try { function()
        listing = os.iorunv("ssh", table.join(SSH_OPTIONS, {host, "launchctl list | grep com.apple.SpringBoard"}), {envs = ssh_env})
    end }
    local pids = {}
    for line in listing:gmatch("[^\n]+") do
        local pid = line:match("^(%d+)")
        if pid then
            pids[#pids + 1] = pid
        end
    end
    local springboard = table.concat(pids, "\n")

    local unique = path.join("/tmp", string.format("sbdriver_%d_%d.dylib", os.time(), math.random(0, 32767)))
    local remote = "printf '%s' \"" .. command .. "\" > /tmp/sbcmd; cp /tmp/sbdriver.dylib " .. unique
        .. "; /tmp/undim >/dev/null 2>&1; /usr/bin/cynject " .. springboard .. " " .. unique
        .. " 2>&1; sleep 1; rm -f " .. unique
        .. "; echo '---OUT---'; cat /tmp/sbcmd.out 2>&1; /tmp/screenshot /tmp/shot.png >/dev/null 2>&1"
    try { function()
        os.runv("ssh", table.join(SSH_OPTIONS, {host, remote}), {envs = ssh_env})
    end }

    local target = here .. "/" .. out_name
    local fetched = false
    try { function()
        os.runv("scp", table.join(SSH_OPTIONS, {host .. ":/tmp/shot.png", target}),
            {stdout = os.nuldev(), stderr = os.nuldev(), envs = ssh_env})
        fetched = true
    end }
    if fetched then
        print("shot: " .. target)
    end
    os.rm(askpass_dir)
end

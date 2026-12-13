local function read_pin(schema_path)
    local pin_path = path.join(path.directory(schema_path), "PIN")
    if not os.isfile(pin_path) then
        return nil, "missing " .. pin_path
    end
    local commit, digest = io.readfile(pin_path):match("^(%x+)\n(%x+)\n?$")
    if not commit or #commit ~= 40 or #digest ~= 64 then
        return nil, pin_path .. " must hold the 40-digit TDLib commit and the 64-digit sha256 of td_api.tl, one per line"
    end
    return {commit = commit, digest = digest}
end

-- The commit the tdlib package of a project text builds. The text is xmake.lua with the files it includes, so the
-- package may live in any of them.
function built_commit(text)
    local start = text:find('package("tdlib")', 1, true)
    if not start then
        return nil
    end
    local stop = text:find("package_end()", start, true) or #text
    return text:sub(start, stop):match('add_versions%("[^"]+",%s*"(%x+)"%)')
end

function verify(schema_path, xmake_lua)
    local pin, problem = read_pin(schema_path)
    if not pin then
        return problem
    end
    local digest = hash.sha256(schema_path)
    if digest ~= pin.digest then
        return string.format("%s does not match the sha256 in tdlib/PIN (file %s, pinned %s); the schema is vendored unmodified, so update it with: xmake lua tools/tdlib/update.lua <commit>", schema_path, digest, pin.digest)
    end
    local built = built_commit(import("tools.build.project_text", {rootdir = path.join(os.scriptdir(), "..", "..")}).collect(xmake_lua))
    if not built then
        return "no tdlib package version found in " .. xmake_lua
    end
    if built ~= pin.commit then
        return string.format("tdlib/PIN names TDLib commit %s but the tdlib package in %s builds %s; the generated models must describe the library that ships", pin.commit, xmake_lua, built)
    end
    return nil
end

function fetch(commit, schema_path)
    assert(commit:match("^%x+$") and #commit == 40, "pass the full 40-digit TDLib commit")
    local url = string.format("https://raw.githubusercontent.com/tdlib/td/%s/td/generate/scheme/td_api.tl", commit)
    local scratch = path.join(os.getenv("HOME"), ".revenant", "cache", "tdlib-pin")
    os.mkdir(scratch)
    local download = path.join(scratch, "td_api.tl")
    os.vrunv("curl", {"-fsSL", url, "-o", download})
    os.cp(download, schema_path)
    os.rm(scratch)
    local digest = hash.sha256(schema_path)
    io.writefile(path.join(path.directory(schema_path), "PIN"), commit .. "\n" .. digest .. "\n")
    return digest
end

import("pin", {rootdir = os.scriptdir()})

function main(commit)
    local root = path.join(os.scriptdir(), "..", "..")
    local schema_path = path.absolute(path.join(root, "tdlib", "td_api.tl"))
    local digest = pin.fetch(commit, schema_path)
    print(string.format("tdlib/td_api.tl is now TDLib %s (sha256 %s)", commit, digest))
    print("next: point the tdlib package in xmake/packages.lua at the same commit, then rebuild; the build fails until both agree")
end

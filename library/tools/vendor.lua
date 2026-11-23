import("core.base.json")

local FORMAT = 1
local NOT_VENDORED = {tests = true, examples = true}

local function list_files(root)
    local names = {}
    for _, file in ipairs(os.files(path.join(root, "**"))) do
        if path.filename(file):sub(1, 1) ~= "." then
            table.insert(names, path.relative(file, root))
        end
    end
    table.sort(names)
    return names
end

local function is_vendored(relative)
    local top = relative:match("^([^/]+)/")
    return not (top and NOT_VENDORED[top])
end

local function digests(root, names)
    local found = {}
    for _, relative in ipairs(names) do
        found[relative] = hash.sha256(path.join(root, relative))
    end
    return found
end

local function encode_map(entries, indent)
    local keys = {}
    for key in pairs(entries) do
        table.insert(keys, key)
    end
    table.sort(keys)
    local lines = {}
    for _, key in ipairs(keys) do
        table.insert(lines, indent .. json.encode(key) .. ": " .. json.encode(entries[key]))
    end
    return table.concat(lines, ",\n")
end

function write_manifest(library_root, out, settings)
    local uigen = path.join(path.absolute(library_root), "uigen")
    local names = {}
    for _, relative in ipairs(list_files(uigen)) do
        if is_vendored(relative) then
            table.insert(names, relative)
        end
    end
    local files = digests(uigen, names)
    local text = table.concat({
        "{",
        "  \"format\": " .. FORMAT .. ",",
        "  \"library\": " .. json.encode({name = "uigen", version = settings.version or "unversioned", commit = settings.commit or "unknown"}) .. ",",
        "  \"vendorDir\": \"vendor/uigen\",",
        "  \"app\": " .. json.encode({config = settings.config or "uigen.json", templateDir = settings.templateDir or "templates"}) .. ",",
        "  \"files\": {",
        encode_map(files, "    "),
        "  }",
        "}",
        "",
    }, "\n")
    io.writefile(out, text)
    return #names
end

local function read_manifest(file)
    local manifest = json.decode(io.readfile(file))
    if manifest.format ~= FORMAT then
        raise("%s", "vendor manifest " .. file .. " has format " .. tostring(manifest.format) .. ", expected " .. FORMAT)
    end
    return manifest
end

function verify(vendor_dir, manifest_file)
    local manifest = read_manifest(manifest_file)
    local expected = manifest.files
    local problems = {}
    local present = {}
    for _, relative in ipairs(list_files(vendor_dir)) do
        present[relative] = true
    end
    local wanted = {}
    for relative in pairs(expected) do
        table.insert(wanted, relative)
    end
    table.sort(wanted)
    for _, relative in ipairs(wanted) do
        if not present[relative] then
            table.insert(problems, "missing " .. relative)
        elseif hash.sha256(path.join(vendor_dir, relative)) ~= expected[relative] then
            table.insert(problems, "changed " .. relative)
        end
    end
    for relative in pairs(present) do
        if expected[relative] == nil then
            table.insert(problems, "extra " .. relative)
        end
    end
    table.sort(problems)
    return problems
end

function self_test()
    local work = path.join(os.tmpdir(), "uigen-vendor-selftest")
    os.tryrm(work)
    local failures = 0
    local function expect(condition, label)
        if not condition then
            failures = failures + 1
            io.write("FAIL " .. label .. "\n")
        end
    end
    local function put(root, relative, text)
        local file = path.join(root, relative)
        os.mkdir(path.directory(file))
        io.writefile(file, text)
    end

    local library = path.join(work, "library")
    put(library, "uigen/generator/generate.lua", "generate\n")
    put(library, "uigen/runtime/UGTableRow.m", "row\n")
    put(library, "uigen/tests/selftest.lua", "not vendored\n")
    put(library, "uigen/examples/toy/uigen.json", "not vendored\n")
    local manifest = path.join(work, "uigen.manifest.json")
    expect(write_manifest(library, manifest, {version = "0.1.0", commit = "abc"}) == 2, "the manifest lists the vendored files only")

    local copy = path.join(work, "vendor", "uigen")
    put(copy, "generator/generate.lua", "generate\n")
    put(copy, "runtime/UGTableRow.m", "row\n")
    expect(#verify(copy, manifest) == 0, "a copy that matches the manifest passes")

    put(copy, "runtime/UGTableRow.m", "edited\n")
    local changed = verify(copy, manifest)
    expect(#changed == 1 and changed[1] == "changed runtime/UGTableRow.m", "an edited file is reported as changed")
    put(copy, "runtime/UGTableRow.m", "row\n")

    put(copy, "generator/extra.lua", "extra\n")
    local extra = verify(copy, manifest)
    expect(#extra == 1 and extra[1] == "extra generator/extra.lua", "an added file is reported as extra")
    os.rm(path.join(copy, "generator", "extra.lua"))

    os.rm(path.join(copy, "runtime", "UGTableRow.m"))
    local missing = verify(copy, manifest)
    expect(#missing == 1 and missing[1] == "missing runtime/UGTableRow.m", "a removed file is reported as missing")

    os.tryrm(work)
    io.write(string.format("uigen vendor self-test: %d failure(s)\n", failures))
    if failures > 0 then
        raise("%s", "uigen vendor self-test failed")
    end
end

function main(...)
    local args = {...}
    local command = args[1]
    if command == "manifest" and #args >= 3 then
        local settings = {}
        for index = 4, #args do
            local key, value = args[index]:match("^(%w+)=(.*)$")
            if not key then
                raise("%s", "manifest settings are key=value, got '" .. args[index] .. "'")
            end
            settings[key] = value
        end
        local count = write_manifest(args[2], args[3], settings)
        print("wrote " .. args[3] .. " with " .. count .. " file(s)")
        return 0
    elseif command == "check" and #args == 3 then
        local problems = verify(args[2], args[3])
        for _, problem in ipairs(problems) do
            print(problem)
        end
        if #problems > 0 then
            raise("%s", "vendored copy does not match " .. args[3] .. " (" .. #problems .. " problem(s))")
        end
        print("vendored copy matches " .. args[3])
        return 0
    elseif command == "self-test" then
        self_test()
        return 0
    end
    print("usage: vendor.lua manifest <library-root> <out.json> [version=V] [commit=C] [config=F] [templateDir=D]")
    print("       vendor.lua check <vendor-dir> <manifest.json>")
    print("       vendor.lua self-test")
    raise("%s", "vendor.lua: unknown or incomplete command")
end

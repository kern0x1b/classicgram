import("facade", {rootdir = os.scriptdir()})

local function write_if_changed(file, content)
    if os.isfile(file) and io.readfile(file) == content then
        return false
    end
    io.writefile(file, content)
    return true
end

local function client_files(root)
    local files = {}
    for _, file in ipairs(os.files(path.join(root, "src", "TDLibClient", "TGClient*.h"))) do
        files[#files + 1] = {path = path.relative(file, root), text = io.readfile(file)}
    end
    local senders = path.join(root, "build", "generated", "tdlib", "TGClient+TDSenders.h")
    if not os.isfile(senders) then
        raise("services facade: " .. path.relative(senders, root) .. " is missing; generate the TDLib senders first")
    end
    files[#files + 1] = {path = path.relative(senders, root), text = io.readfile(senders)}
    return files
end

local function spec_files(root)
    local files = os.files(path.join(root, "services", "*.lua"))
    table.sort(files)
    return files
end

local function load_spec(root, file)
    return import(path.basename(file), {rootdir = path.join(root, "services")}).facade()
end

local function sorted_keys(set)
    local list = {}
    for key in pairs(set) do list[#list + 1] = key end
    table.sort(list)
    return list
end

function build(root)
    local api = facade.client_api(client_files(root))
    local outputs, problems = {}, {}
    for _, file in ipairs(spec_files(root)) do
        local class = path.basename(file)
        local services = path.join(root, "src", "Services")
        if not os.isfile(path.join(services, class .. ".h")) then
            problems[#problems + 1] = "services/" .. class .. ".lua: src/Services/" .. class .. ".h does not exist"
        else
            local spec = load_spec(root, file)
            local methods, problem = facade.resolve(class, spec, api)
            if not methods then
                problems[#problems + 1] = problem
            else
                outputs[class .. "+Facade.h"] = facade.header(class, methods, spec.imports or {})
                outputs[class .. "+Facade.m"] = facade.implementation(class, methods)
                for _, ext in ipairs({".h", ".m"}) do
                    local source = "src/Services/" .. class .. ext
                    local text = io.readfile(path.join(services, class .. ext))
                    for _, problem in ipairs(facade.collisions(methods, source, text)) do
                        problems[#problems + 1] = problem
                    end
                end
            end
        end
    end
    return outputs, problems
end

function generate(root, out_dir)
    local outputs, problems = build(root)
    if #problems > 0 then
        raise("services facade: " .. table.concat(problems, "; "))
    end
    os.mkdir(out_dir)
    for _, name in ipairs(sorted_keys(outputs)) do
        write_if_changed(path.join(out_dir, name), outputs[name])
    end
    for _, existing in ipairs(os.files(path.join(out_dir, "*"))) do
        if not outputs[path.filename(existing)] then
            os.rm(existing)
        end
    end
end

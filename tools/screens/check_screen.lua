function main(...)
    local arguments = {...}
    if #arguments < 2 then
        raise("usage: check_screen.lua <output dir> <screens/area/name.tsx> ...")
    end
    local root = os.curdir()
    local generate = import("library.uigen.generator.generate", {rootdir = root})
    local settings = generate.manifest_settings(path.join(root, "uigen.app.json"))
    local output = path.absolute(arguments[1])
    local specs = {}
    for index = 2, #arguments do
        local spec = path.absolute(arguments[index], root)
        if not os.isfile(spec) then
            raise("no such spec: " .. arguments[index])
        end
        specs[#specs + 1] = spec
    end
    os.tryrm(output)
    settings.specs = specs
    settings.output_dir = output
    generate.generate(settings)
    for _, file in ipairs(os.files(path.join(output, "*"))) do
        print(path.filename(file))
    end
end

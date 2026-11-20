function main(...)
    local arguments = {...}
    if #arguments < 2 then
        raise("usage: check_screen.lua <output dir> <screens/area/name.tsx> ...")
    end
    local root = os.curdir()
    local generate = import("library.uigen.generator.generate", {rootdir = root})
    local manifest = import("library.uigen.generator.manifest", {rootdir = root})
    local listed = manifest.load(path.join(root, "uigen.app.json"))
    local settings = generate.settings_for(listed.root, listed.config, listed.overrides)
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

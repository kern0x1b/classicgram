function main(...)
    local root = os.curdir()
    local generate = import("library.uigen.generator.generate", {rootdir = root})
    local out = path.join(os.tmpdir(), "uigen-golden-new")
    os.tryrm(out)
    os.mkdir(out)
    generate.generate(generate.settings_for(root, path.join(root, "uigen.json"), {output = out}))
    local expected = path.join(root, "tests", "uigen_golden", "expected")
    for _, prefix in ipairs({...}) do
        for _, file in ipairs(os.files(path.join(out, prefix .. "*"))) do
            os.cp(file, path.join(expected, path.filename(file)))
        end
    end
end

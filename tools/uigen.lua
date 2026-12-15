local ROOT = path.absolute(path.join(os.scriptdir(), ".."))
local LIBRARY = {rootdir = ROOT}

function generate()
    return import("library.uigen.generator.generate", LIBRARY)
end

function copy()
    return import("library.uigen.generator.copy", LIBRARY)
end

function manifest()
    return import("library.uigen.generator.manifest", LIBRARY)
end

function screen()
    return import("library.uigen.generator.screen", LIBRARY)
end

function reader()
    return import("library.uigen.spec.reader", LIBRARY)
end

function checker()
    return import("library.uigen.spec.checker", LIBRARY)
end

function registry()
    return import("library.uigen.spec.registry", LIBRARY)
end

function neutral()
    return import("library.uigen.lint.neutral_names", LIBRARY)
end

function runtime_dir()
    return path.join(ROOT, "library", "uigen", "runtime")
end

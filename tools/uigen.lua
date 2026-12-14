local ROOT = path.absolute(path.join(os.scriptdir(), ".."))
local LIBRARY = {rootdir = ROOT}

return {
    generate = import("library.uigen.generator.generate", LIBRARY),
    copy = import("library.uigen.generator.copy", LIBRARY),
    manifest = import("library.uigen.generator.manifest", LIBRARY),
    screen = import("library.uigen.generator.screen", LIBRARY),
    reader = import("library.uigen.spec.reader", LIBRARY),
    checker = import("library.uigen.spec.checker", LIBRARY),
    neutral = import("library.uigen.lint.neutral_names", LIBRARY),
    runtime_dir = path.join(ROOT, "library", "uigen", "runtime"),
}

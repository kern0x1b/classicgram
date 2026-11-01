import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local RAW = [[\bUIGraphics(?:BeginImageContext(?:WithOptions)?|EndImageContext|GetImageFromCurrentImageContext)\b]]
local HELPER = {["TGImageRender.m"] = true}

local function offenders_in(file, text)
    if HELPER[path.filename(file)] then return {} end
    return tree.hits(file, text, RAW,
        "opens a raw image context; render through TGRenderImage, the app's block renderer")
end

function self_test()
    local file = "src/Theme/TGIcons+MenuGlyphs.m"
    tree.ensure(#offenders_in(file,
        "\tUIGraphicsBeginImageContextWithOptions(CGSizeMake(side, side), NO, 0);\n"
        .. "\tUIImage *image = UIGraphicsGetImageFromCurrentImageContext();\n"
        .. "\tUIGraphicsEndImageContext();\n") == 3,
        "each of the three raw image-context calls must be reported")
    tree.ensure(#offenders_in(file, "\tUIImage *image = TGRenderImage(CGSizeMake(side, side), NO, 0, ^{\n\t});\n") == 0,
        "the block renderer is the way to draw an image")
    tree.ensure(#offenders_in(file, "\tCGContextRef ctx = UIGraphicsGetCurrentContext();\n") == 0,
        "reading the current context is not opening one")
    tree.ensure(#offenders_in("src/Utilities/TGImageRender.m",
        "\tUIGraphicsBeginImageContextWithOptions(size, opaque, scale);\n") == 0,
        "the helper itself is the one place that opens the context")
end

function main(args)
    return tree.report("lint-raw-image-contexts", tree.scan(tree.root_argument(args), offenders_in),
        "every image is rendered through TGRenderImage",
        "%d raw image-context call(s)")
end

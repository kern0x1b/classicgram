local LOCALIZATION = path.join("src", "Resources", "Localization")

local function convert_to_binary(file)
    local binary = file .. ".binary"
    os.vrunv("xcrun", {"plutil", "-convert", "binary1", "-o", binary, file})
    os.mv(binary, file)
end

function generate(projectdir, outdir)
    local source = path.join(projectdir, LOCALIZATION)
    os.rm(outdir)
    os.cp(source, outdir)
    for _, file in ipairs(os.files(path.join(outdir, "*.lproj", "Localizable.strings"))) do
        convert_to_binary(file)
    end
    return outdir
end

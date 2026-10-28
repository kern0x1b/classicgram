import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local RAW_COLOUR = [[\.(?:text|detailText)Label\.textColor\s*=\s*(TGColourFromHex\([^)]*\)|\[UIColor \w+Color\]|\[UIColor colorWith[^;]{0,120}?\])]]
local ALLOWED = {"[UIColor whiteColor]", "[UIColor clearColor]"}

local function offenders_in(file, text)
    if file:sub(1, 10) == "src/Theme/" then
        return {}
    end
    local found = {}
    for _, m in ipairs(regex.finditer(RAW_COLOUR, text, "")) do
        local colour = regex.group(m, 1)
        if not table.contains(ALLOWED, colour) then
            found[#found + 1] = {path = file, line = tree.line_at(text, m.start),
                reason = string.format("paints a row's text in a colour of its own (%s); the row colours of this app are the theme's, so a change reaches every screen at once", colour)}
        end
    end
    return found
end

function self_test()
    local file = "src/Screens/Settings/TGExampleViewController.m"
    tree.ensure(#offenders_in(file, "\tcell.textLabel.textColor = [UIColor blackColor];\n") > 0,
        "a raw black row title must be reported")
    tree.ensure(#offenders_in(file, "\tcell.detailTextLabel.textColor = TGColourFromHex(0x356596);\n") > 0,
        "a hex copy of a theme colour must be reported")
    tree.ensure(#offenders_in(file, "\tcell.textLabel.textColor = [[TGTheme shared] groupedTitleColour];\n") == 0,
        "the theme's own colour passes")
    tree.ensure(#offenders_in(file, "\tcell.textLabel.textColor = [UIColor whiteColor];\n") == 0,
        "white over a highlighted plate is not a palette choice")
    tree.ensure(#offenders_in(file,
        "\tcell.textLabel.textColor = [UIColor colorWithRed:0.8f green:0.2f blue:0.2f alpha:1.0f];\n") > 0,
        "a colour spelled out in components is a palette choice too, and the fence missed those")
    tree.ensure(#offenders_in("src/Theme/TGTheme.m", "\tcell.textLabel.textColor = [UIColor blackColor];\n") == 0,
        "the theme itself is where a colour is allowed to be named")
    print("lint-row-colours: self-test passed")
    return 0
end

function main(args)
    if tree.has_flag(args, "--self-test") then
        return self_test()
    end
    local found = {}
    for _, file in ipairs(tree.walk(tree.root_argument(args))) do
        table.join2(found, offenders_in(file, tree.read(file)))
    end
    return tree.report("lint-row-colours", found,
        "every row's text takes its colour from the theme", "%d row colour(s) written out by hand")
end

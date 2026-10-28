import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local WHITE_BACKGROUND = [==[self\.(?:view|tableView)\.backgroundColor\s*=\s*\[UIColor whiteColor\]]==]

local function offenders_in(file, text, baseline)
    if baseline[file] then
        return {}
    end
    local found = {}
    for _, m in ipairs(regex.finditer(WHITE_BACKGROUND, text, "")) do
        found[#found + 1] = {path = file, line = tree.line_at(text, m.start),
            reason = "paints a screen's own background white by hand; the colour a list stands on is the theme's, so one change reaches every screen"}
    end
    return found
end

function self_test()
    local file = "src/Screens/Chat/TGExampleViewController.m"
    tree.ensure(#offenders_in(file, "\tself.view.backgroundColor = [UIColor whiteColor];\n", {}) > 0,
        "a hand-painted white screen background must be reported")
    tree.ensure(#offenders_in(file, "\tself.tableView.backgroundColor = [UIColor whiteColor];\n", {}) > 0,
        "and so must a hand-painted table background")
    tree.ensure(#offenders_in(file, "\tself.view.backgroundColor = [[TGTheme shared] listBackgroundColour];\n", {}) == 0,
        "the theme's colour passes")
    tree.ensure(#offenders_in(file, "\tcell.backgroundColor = [UIColor whiteColor];\n", {}) == 0,
        "a cell is not a screen background and has its own fence")
    tree.ensure(#offenders_in(file, "\tself.view.backgroundColor = [UIColor whiteColor];\n", {[file] = true}) == 0,
        "a screen the baseline names is left alone")
    print("lint-screen-backgrounds: self-test passed")
    return 0
end

function main(args)
    if tree.has_flag(args, "--self-test") then
        return self_test()
    end
    local positional = {}
    for _, arg in ipairs(args) do
        if arg:sub(1, 2) ~= "--" then
            positional[#positional + 1] = arg
        end
    end
    local root = positional[1] or "src"
    local baseline = tree.baseline(positional[2] or "scripts/baselines/screen-backgrounds.txt")
    local found = {}
    for _, file in ipairs(tree.walk(root)) do
        table.join2(found, offenders_in(file, tree.read(file), baseline))
    end
    return tree.report("lint-screen-backgrounds", found,
        "every screen takes its background from the theme, bar the ones the baseline names",
        "%d screen background(s) painted by hand")
end

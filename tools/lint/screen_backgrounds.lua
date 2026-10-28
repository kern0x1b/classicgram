import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local WHITE_BACKGROUND = [==[self\.(?:view|tableView)\.backgroundColor\s*=\s*\[UIColor whiteColor\]]==]

local function offenders_in(file, text, baseline)
    if baseline[file] then return {} end
    return tree.hits(file, text, WHITE_BACKGROUND,
        "paints a screen's own background white by hand; the colour a list stands on is the theme's, so one change reaches every screen")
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
end

function main(args)
    local baseline = tree.baseline(tree.positional(args)[2] or "scripts/baselines/screen-backgrounds.txt")
    return tree.report("lint-screen-backgrounds",
        tree.scan(tree.root_argument(args), function(file, text) return offenders_in(file, text, baseline) end),
        "every screen takes its background from the theme, bar the ones the baseline names",
        "%d screen background(s) painted by hand")
end

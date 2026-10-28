import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local GROUPED = "UITableViewStyleGrouped"
local PLAIN = "UITableViewStylePlain"
local LIST_COLOUR = [==[(?:self\.)?tableView\.backgroundColor\s*=\s*\[\s*(?:\[TGTheme shared\]|theme)\s+listBackgroundColour\s*\]]==]
local PLAIN_HAIRLINE = [==[separatorColor\s*=\s*\[\s*(?:\[TGTheme shared\]|theme)\s+separatorColour\s*\]]==]
local OWN_TILE = [==[imageNamed:@"SettingsBackground(?:\.png)?"]==]

local function offenders_in(file, text, skip_style_check)
    if file:sub(-#"TGListBackground.m") == "TGListBackground.m" then
        return {}
    end
    local found = {}
    for _, m in ipairs(regex.finditer(OWN_TILE, text, "")) do
        found[#found + 1] = {path = file, line = tree.line_at(text, m.start),
            reason = "reaches for the settings tile itself; the one place that decides what a grouped list stands on is TGGroupedListBackground"}
    end
    if not skip_style_check and (not tree.contains_text(text, GROUPED) or tree.contains_text(text, PLAIN)) then
        return found
    end
    for _, m in ipairs(regex.finditer(LIST_COLOUR, text, "")) do
        found[#found + 1] = {path = file, line = tree.line_at(text, m.start),
            reason = "stands a grouped list on the theme's plain list colour; a grouped list stands on the settings tile through TGGroupedListBackground"}
    end
    for _, m in ipairs(regex.finditer(PLAIN_HAIRLINE, text, "")) do
        found[#found + 1] = {path = file, line = tree.line_at(text, m.start),
            reason = "rules a grouped list with the plain hairline; the grouped lists are ruled in groupedSeparatorColour, which is the bluer line of the original"}
    end
    return found
end

function self_test()
    local file = "src/Screens/Settings/TGExampleViewController.m"
    local grouped = "\tself = [super initWithStyle:UITableViewStyleGrouped];\n"
    tree.ensure(#offenders_in(file, grouped
        .. "\tself.tableView.backgroundColor = [[TGTheme shared] listBackgroundColour];\n") > 0,
        "a grouped list left on the plain list colour must be reported")
    tree.ensure(#offenders_in(file, grouped .. "\tself.tableView.backgroundColor = [theme listBackgroundColour];\n") > 0,
        "the shorthand through a local theme variable is the same defect")
    tree.ensure(#offenders_in(file, grouped .. "\tself.tableView.backgroundColor = TGGroupedListBackground();\n") == 0,
        "the shared tile passes")
    tree.ensure(#offenders_in("src/Screens/ChatList/TGChatListViewController.m",
        "\tUITableView *table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];\n"
        .. "\ttable.backgroundColor = [[TGTheme shared] listBackgroundColour];\n") == 0,
        "a plain list is white, as it always was")
    tree.ensure(#offenders_in(file, grouped .. "\tself.tableView.separatorColor = [[TGTheme shared] separatorColour];\n") > 0,
        "a grouped list ruled with the plain hairline must be reported")
    tree.ensure(#offenders_in(file, grouped
        .. "\tself.tableView.separatorColor = [[TGTheme shared] groupedSeparatorColour];\n") == 0,
        "the grouped hairline passes")
    tree.ensure(#offenders_in(file, '\tUIImage *tile = [UIImage imageNamed:@"SettingsBackground.png"];\n') > 0,
        "a screen building the tiled colour of its own must be reported")
    print("lint-grouped-background: self-test passed")
    return 0
end

function main(args)
    if tree.has_flag(args, "--self-test") then
        return self_test()
    end
    local found = tree.grouped_offenders(tree.root_argument(args), offenders_in)
    return tree.report("lint-grouped-background", found,
        "every grouped list stands on the settings tile and is ruled with the grouped hairline, and one place decides what the tile is",
        "%d grouped list(s) out of the grouped look")
end

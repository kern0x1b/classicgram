import("tree", {rootdir = os.scriptdir()})

local LIST_COLOUR = [==[(?:self\.)?tableView\.backgroundColor\s*=\s*\[\s*(?:\[TGTheme shared\]|theme)\s+listBackgroundColour\s*\]]==]
local PLAIN_HAIRLINE = [==[separatorColor\s*=\s*\[\s*(?:\[TGTheme shared\]|theme)\s+separatorColour\s*\]]==]
local OWN_TILE = [==[imageNamed:@"SettingsBackground(?:\.png)?"]==]

local function offenders_in(file, text, shared)
    if file:sub(-18) == "TGListBackground.m" then return {} end
    local found = tree.hits(file, text, OWN_TILE,
        "reaches for the settings tile itself; the one place that decides what a grouped list stands on is TGGroupedListBackground")
    if shared or tree.grouped_style(text) then
        table.join2(found, tree.hits(file, text, LIST_COLOUR,
            "stands a grouped list on the theme's plain list colour; a grouped list stands on the settings tile through TGGroupedListBackground"))
        table.join2(found, tree.hits(file, text, PLAIN_HAIRLINE,
            "rules a grouped list with the plain hairline; the grouped lists are ruled in groupedSeparatorColour, which is the bluer line of the original"))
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
end

function main(args)
    return tree.report("lint-grouped-background", tree.grouped_offenders(tree.root_argument(args), offenders_in),
        "every grouped list stands on the settings tile and is ruled with the grouped hairline, and one place decides what the tile is",
        "%d grouped list(s) out of the grouped look")
end

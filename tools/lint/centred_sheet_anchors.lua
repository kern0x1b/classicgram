import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local CENTRED = [[showFromRect:\s*CGRectMake\(\s*CGRectGetMid[XY]\(]]

local function offenders_in(file, text)
    return tree.hits(file, text, CENTRED,
        "anchors an action sheet to the middle of its view on iPad; pass the rect of the row or control it opens from, or its bar button item")
end

function self_test()
    local file = "src/Screens/Chat/TGChatViewController+ActionHandlers.m"
    tree.ensure(#offenders_in(file,
        "\t[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];\n") > 0,
        "a sheet anchored to the centre of its view must be reported")
    tree.ensure(#offenders_in(file,
        "\t[sheet tg_showFromRect:CGRectMake(\n\t\tCGRectGetMidX(view.bounds), CGRectGetMidY(view.bounds), 1, 1) inView:view];\n") > 0,
        "a centred anchor split across lines must be reported")
    tree.ensure(#offenders_in(file,
        "\t[sheet tg_showFromRect:[self rectForRowWithIdentifier:@\"clear_recent\"] inView:self.tableView];\n") == 0,
        "an anchor taken from the row that opened the sheet passes")
    tree.ensure(#offenders_in(file,
        "\t[sheet tg_showFromBarButtonItem:self.navigationItem.rightBarButtonItem inView:self.view];\n") == 0,
        "an anchor taken from a bar button item passes")
    tree.ensure(#offenders_in(file,
        "\tCGRect frame = CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1);\n") == 0,
        "a centred rect that no sheet uses is not an anchor")
end

function main(args)
    return tree.report("lint-centred-sheet-anchors", tree.scan(tree.root_argument(args), offenders_in),
        "every action sheet on iPad is anchored to the row, control or bar button item it opens from",
        "%d centred action sheet anchor(s)")
end

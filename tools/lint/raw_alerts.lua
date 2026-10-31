import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local RAW = [[\bUI(?:AlertView|ActionSheet)\s+(?:alloc|new)\b]]
local HOUSE = {["TGAlertView.m"] = true, ["TGActionSheet.m"] = true}

local function offenders_in(file, text)
    if HOUSE[path.filename(file)] then return {} end
    return tree.hits(file, text, RAW,
        "allocates a raw UIAlertView or UIActionSheet; build it as TGAlertView or TGActionSheet, the app's wrappers")
end

function self_test()
    local file = "src/Screens/Chat/TGChatViewController+Alerts.m"
    tree.ensure(#offenders_in(file,
        "\tUIAlertView *ask = [[UIAlertView alloc]\n"
        .. "\t\tinitWithTitle:nil message:nil delegate:nil cancelButtonTitle:nil otherButtonTitles:nil];\n") > 0,
        "a raw UIAlertView allocation must be reported")
    tree.ensure(#offenders_in(file, "\tUIAlertView *ask = [UIAlertView alloc];\n") > 0,
        "a split UIAlertView allocation must be reported")
    tree.ensure(#offenders_in(file, "\tUIActionSheet *sheet = [[UIActionSheet alloc] initWithTitle:nil delegate:self\n") > 0,
        "a raw UIActionSheet allocation must be reported")
    tree.ensure(#offenders_in(file, "\tUIActionSheet *sheet = [UIActionSheet new];\n") > 0,
        "a raw UIActionSheet created with new must be reported")
    tree.ensure(#offenders_in(file, "\tTGAlertView *ask = [[TGAlertView alloc]\n") == 0,
        "the house alert is not a raw allocation")
    tree.ensure(#offenders_in(file, "\tTGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:nil delegate:self\n") == 0,
        "the house action sheet is not a raw allocation")
    tree.ensure(#offenders_in(file, "- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {\n") == 0,
        "a typed parameter is not an allocation")
    tree.ensure(#offenders_in("src/Views/TGAlertView.m", "\tUIAlertView *base = [UIAlertView alloc];\n") == 0,
        "the house wrapper may allocate the system class")
    tree.ensure(#offenders_in("src/Utilities/TGActionSheet.m", "\tUIActionSheet *base = [UIActionSheet alloc];\n") == 0,
        "the house wrapper may allocate the system class")
end

function main(args)
    return tree.report("lint-raw-alerts", tree.scan(tree.root_argument(args), offenders_in),
        "every alert and action sheet is built through TGAlertView or TGActionSheet",
        "%d raw UIAlertView or UIActionSheet allocation(s)")
end

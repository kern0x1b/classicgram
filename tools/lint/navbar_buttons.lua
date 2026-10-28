import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local ASSIGNMENT = [[navigationItem\.(?:left|right)BarButtonItems?\s*=\s*(.{0,400}?);]]
local SYSTEM_BUTTON = [[buttonWithType:UIButtonType(?:System|RoundedRect)]]
local SYSTEM_ITEM = [[\[\s*UIBarButtonItem\s+alloc\s*\]\s*init(?:WithTitle|WithBarButtonSystemItem)]]

local function offenders_in(file, text)
    local found = tree.hits(file, text, SYSTEM_BUTTON,
        "builds a system button; on the iOS 6 SDK that is the grey rounded rectangle, and this app draws its own plate through TGIcons")
    for _, m in ipairs(regex.finditer(ASSIGNMENT, text, "s")) do
        local body = regex.group(m, 1)
        if regex.search(SYSTEM_ITEM, body, "") and not tree.contains_any(body, {"TGIcons", "initWithCustomView"}) then
            found[#found + 1] = {path = file, line = tree.line_at(text, m.start),
                reason = "puts a system bar button in the navigation bar; this app draws its own plate through TGIcons"}
        end
    end
    return found
end

function self_test()
    local file = "src/Screens/Chat/TGQuotePickerViewController.m"
    tree.ensure(#offenders_in(file,
        "\tself.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc]\n"
        .. '\t\tinitWithTitle:@"Done" style:UIBarButtonItemStyleDone target:self action:@selector(go)];\n') > 0,
        "a system bar button in the navigation bar must be reported")
    tree.ensure(#offenders_in(file,
        "\tself.navigationItem.rightBarButtonItem =\n"
        .. "\t\t[TGIcons headerBarButtonItemWithTitle:@\"Done\" bold:YES target:self action:@selector(go)];\n") == 0,
        "the shared plate passes")
    tree.ensure(#offenders_in(file,
        "\tself.navigationItem.leftBarButtonItem =\n"
        .. "\t\t[[UIBarButtonItem alloc] initWithCustomView:view];\n") == 0,
        "a custom view is the app drawing its own button")
    tree.ensure(#offenders_in(file,
        "\tbar.items = @[ [[UIBarButtonItem alloc] "
        .. "initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(go)] ];\n") == 0,
        "a toolbar over a picker is system chrome and is left alone")
    tree.ensure(#offenders_in(file, "\tUIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];\n") > 0,
        "a system button inside a screen must be reported too")
    tree.ensure(#offenders_in(file, "\tUIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];\n") == 0,
        "a custom button is the app drawing its own")
end

function main(args)
    return tree.report("lint-navbar-buttons", tree.scan(tree.root_argument(args), offenders_in),
        "every button in a navigation bar and every button in a screen is drawn by this app",
        "%d system button(s) in a navigation bar")
end

import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local SYSTEM_BUTTON = [[buttonWithType:UIButtonType(?:System|RoundedRect)]]
local SYSTEM_ITEM = [[UIBarButtonSystemItem(\w+)]]
local SYSTEM_STYLE = [[UIBarButtonItemStyleDone]]
local STOCK_EDIT = [[\.editButtonItem]]
local SPACERS = {FlexibleSpace = true, FixedSpace = true}
local PICKER_TOOLBAR = "a toolbar over a date or countdown picker is system chrome"
local PICKER_TOOLBARS = {
    ["src/Screens/Settings/TGAccountSettingsViewController.m"] = PICKER_TOOLBAR .. " (birthday sheet)",
    ["src/Screens/Contacts/TGContactsViewController+Birthdays.m"] = PICKER_TOOLBAR .. " (birthday sheet)",
    ["src/Screens/ChatList/TGChatListViewController+Table.m"] = PICKER_TOOLBAR .. " (mute picker)",
    ["src/Screens/Chat/TGChatViewController+SendOptions.m"] = PICKER_TOOLBAR .. " (schedule picker)",
    ["src/Screens/Chat/TGSavedMessagesDataSource+Menus.m"] = PICKER_TOOLBAR .. " (date range picker)",
    ["src/Screens/Contacts/TGInviteLinksViewController+Editing.m"] = PICKER_TOOLBAR .. " (expiry picker)",
    ["src/Screens/Business/TGBusinessMessageViewController.m"] = PICKER_TOOLBAR .. " (date picker)",
    ["src/Screens/Stars/TGPrepaidGiveawayViewController.m"] = PICKER_TOOLBAR .. " (date picker)",
    ["src/Screens/Stars/TGPrepaidGiveawayEditorViewController.m"] = PICKER_TOOLBAR .. " (date picker)",
}

local function key_of(file)
    return file:match("src/.*$") or file
end

local function on_picker_toolbar_list(file)
    return PICKER_TOOLBARS[key_of(file)] ~= nil
end

-- The lines of the picker toolbars in a text: from a UIToolbar allocation to the line that sets its items. Only these
-- lines are exempt, and only in a file that builds a picker toolbar (PICKER_TOOLBARS); a system bar item anywhere else
-- in such a file is reported.
local TOOLBAR_OPEN = "UIToolbar alloc]"
local TOOLBAR_ITEMS = ".items = @["

local function picker_toolbar_lines(text)
    local lines, open, number = {}, nil, 0
    for line in (text .. "\n"):gmatch("([^\n]*)\n") do
        number = number + 1
        if line:find(TOOLBAR_OPEN, 1, true) then
            open = number
        end
        if open and line:find(TOOLBAR_ITEMS, 1, true) then
            for n = open, number do
                lines[n] = true
            end
            open = nil
        end
    end
    return lines
end

local function system_items(file, text)
    local found = {}
    local exempt = on_picker_toolbar_list(file) and picker_toolbar_lines(text) or {}
    for _, m in ipairs(regex.finditer(SYSTEM_ITEM, text, "")) do
        local line = tree.line_at(text, m.start)
        if not SPACERS[regex.group(m, 1)] and not exempt[line] then
            found[#found + 1] = {path = file, line = line,
                reason = "creates a system bar item; this app draws its own plate through TGIcons"}
        end
    end
    for _, hit in ipairs(tree.hits(file, text, SYSTEM_STYLE, "uses the system Done style; this app draws its own plate through TGIcons")) do
        if not exempt[hit.line] then found[#found + 1] = hit end
    end
    for _, hit in ipairs(tree.hits(file, text, STOCK_EDIT, "uses the stock edit button; this app draws its own Edit plate through TGIcons")) do
        if not exempt[hit.line] then found[#found + 1] = hit end
    end
    return found
end

local function offenders_in(file, text)
    local found = tree.hits(file, text, SYSTEM_BUTTON,
        "builds a system button; on the iOS 6 SDK that is the grey rounded rectangle, and this app draws its own plate through TGIcons")
    for _, hit in ipairs(system_items(file, text)) do
        found[#found + 1] = hit
    end
    return found
end

function self_test()
    local nav = "src/Screens/Chat/TGQuotePickerViewController.m"
    local picker = "src/Screens/Chat/TGChatViewController+SendOptions.m"
    local toolbar = "\tUIToolbar *bar = [[UIToolbar alloc] initWithFrame:CGRectZero];\n"
        .. "\tUIBarButtonItem *done = [[UIBarButtonItem alloc] "
        .. "initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(go)];\n"
        .. "\tbar.items = @[ done ];\n"
    tree.ensure(#offenders_in(nav,
        "\tself.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc]\n"
        .. '\t\tinitWithTitle:@"Done" style:UIBarButtonItemStyleDone target:self action:@selector(go)];\n') > 0,
        "a system bar button in the navigation bar must be reported")
    tree.ensure(#offenders_in(nav,
        "\tUIBarButtonItem *done = [[UIBarButtonItem alloc] "
        .. "initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(go)];\n"
        .. "\tself.navigationItem.rightBarButtonItem = done;\n") > 0,
        "a system bar item assigned through a variable is reported where it is made")
    tree.ensure(#offenders_in(nav,
        "\tUIBarButtonItem *add = [[UIBarButtonItem alloc] "
        .. "initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(go)];\n") > 0,
        "a system Add in the navigation bar must be reported")
    tree.ensure(#offenders_in(nav, "\tself.navigationItem.leftBarButtonItem = self.editButtonItem;\n") > 0,
        "the stock edit button must be reported")
    tree.ensure(#offenders_in(nav,
        "\tself.navigationItem.rightBarButtonItem =\n"
        .. "\t\t[TGIcons headerBarButtonItemWithTitle:@\"Done\" bold:YES target:self action:@selector(go)];\n") == 0,
        "the shared plate passes")
    tree.ensure(#offenders_in(nav,
        "\tUIBarButtonItem *space = [[UIBarButtonItem alloc] "
        .. "initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil];\n") == 0,
        "a flexible space is not a button")
    tree.ensure(#offenders_in(nav,
        "\tself.navigationItem.leftBarButtonItem =\n"
        .. "\t\t[[UIBarButtonItem alloc] initWithCustomView:view];\n") == 0,
        "a custom view is the app drawing its own button")
    tree.ensure(#offenders_in(picker, toolbar) == 0,
        "a toolbar over a picker on the picker list is system chrome and is left alone")
    tree.ensure(#offenders_in(picker,
        toolbar .. "\tself.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc]\n"
        .. "\t\tinitWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(go)];\n") == 1,
        "a picker file exempts its picker toolbar only: a system item outside that toolbar is still reported")
    tree.ensure(#offenders_in(nav, toolbar) > 0,
        "a system item in a toolbar off the picker list must be reported")
    tree.ensure(#offenders_in(nav, "\tUIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];\n") > 0,
        "a system button inside a screen must be reported too")
    tree.ensure(#offenders_in(nav, "\tUIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];\n") == 0,
        "a custom button is the app drawing its own")
end

function main(args)
    return tree.report("lint-navbar-buttons", tree.scan(tree.root_argument(args), offenders_in),
        "every button in a navigation bar and every button in a screen is drawn by this app, except a toolbar over a picker",
        "%d system bar item(s) or button(s) outside the picker toolbars")
end

import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local GROUPED = "UITableViewStyleGrouped"
local PLAIN = "UITableViewStylePlain"
local CENTRED = [==[\w[\w.]*\.textLabel\.textAlignment\s*=\s*NSTextAlignmentCenter]==]
local ACTION_COLOUR = "groupedActionColour|accentColour"

local function offenders_in(file, text, skip_style_check)
    if not skip_style_check and (not tree.contains_text(text, GROUPED) or tree.contains_text(text, PLAIN)) then
        return {}
    end
    local found = {}
    for _, m in ipairs(regex.finditer(CENTRED, text, "")) do
        local window = regex.slice(text, math.max(0, m.start - 400), m.start + 400)
        if regex.search(ACTION_COLOUR, window, "") then
            found[#found + 1] = {path = file, line = tree.line_at(text, m.start),
                reason = "centres a row's action in the middle of the row; the 2013 client either stands such an action on a plate through [TGIcons actionButtonInCell:...] or leaves it reading from the leading edge like every other row"}
        end
    end
    return found
end

function self_test()
    local file = "src/Screens/Settings/TGExampleViewController.m"
    local grouped = "\tstyle:UITableViewStyleGrouped\n"
    tree.ensure(#offenders_in(file, grouped
        .. "\tcell.textLabel.textAlignment = NSTextAlignmentCenter;\n"
        .. "\tcell.textLabel.textColor = [[TGTheme shared] groupedActionColour];\n") > 0,
        "a centred blue row must be reported")
    tree.ensure(#offenders_in(file, grouped
        .. "\tcell.textLabel.textAlignment = TGLocalizedLeadingTextAlignment();\n"
        .. "\tcell.textLabel.textColor = [[TGTheme shared] groupedActionColour];\n") == 0,
        "an action reading from the leading edge passes")
    tree.ensure(#offenders_in(file, grouped
        .. "\t[TGIcons actionButtonInCell:cell title:title kind:TGActionButtonKindNeutral "
        .. "target:self action:@selector(go)];\n") == 0,
        "the plate passes")
    tree.ensure(#offenders_in(file, grouped
        .. "\tcell.textLabel.textAlignment = NSTextAlignmentCenter;\n"
        .. "\tcell.textLabel.textColor = [[TGTheme shared] secondaryTextColour];\n") == 0,
        "a centred line that is not an action - a status, an empty list - is not a button")
    print("lint-centred-action-rows: self-test passed")
    return 0
end

function main(args)
    if tree.has_flag(args, "--self-test") then
        return self_test()
    end
    local found = tree.grouped_offenders(tree.root_argument(args), offenders_in)
    return tree.report("lint-centred-action-rows", found,
        "every action in a grouped list is a plate or reads from the leading edge",
        "%d centred action row(s)")
end

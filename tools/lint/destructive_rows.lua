import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local DESTRUCTIVE_LABEL = [==[\w+\.textLabel\.textColor\s*=\s*[^;]{0,200}?groupedDestructiveColour]==]
local GROUPED = "UITableViewStyleGrouped"
local VALUE_SHOWN = [==[\.detailTextLabel\.text\s*=\s*(?!nil|@"")]==]

local function shows_a_value_near(text, position)
    return regex.search(VALUE_SHOWN, regex.slice(text, math.max(0, position - 600), position + 600), "") ~= nil
end

local function offenders_in(file, text, grouped_classes)
    if not tree.contains_text(text, GROUPED) then
        local shared = false
        for name in pairs(tree.classes_in(text)) do
            shared = shared or (grouped_classes ~= nil and grouped_classes[name] == true)
        end
        if not shared then
            return {}
        end
    end
    local found = {}
    for _, m in ipairs(regex.finditer(DESTRUCTIVE_LABEL, text, "s")) do
        if not shows_a_value_near(text, m.start) then
            found[#found + 1] = {path = file, line = tree.line_at(text, m.start),
                reason = "paints a row's own label red; a destructive action in a grouped list is the red plate through [TGIcons actionButtonInCell:...], not red text on a row"}
        end
    end
    return found
end

function self_test()
    local file = "src/Screens/Settings/TGExampleViewController.m"
    local grouped = "\tstyle:UITableViewStyleGrouped\n"
    tree.ensure(#offenders_in(file, grouped
        .. "\tcell.textLabel.textColor = [[TGTheme shared] groupedDestructiveColour];\n") > 0,
        "a red row label must be reported")
    tree.ensure(#offenders_in(file, grouped .. "\tcell.textLabel.textColor = [theme groupedDestructiveColour];\n") > 0,
        "the shorthand through a local theme variable is the same defect")
    tree.ensure(#offenders_in(file, grouped
        .. "\tcell.textLabel.textColor = cancelling ? [[TGTheme shared] groupedActionColour]\n"
        .. "\t\t\t\t\t\t\t\t\t\t\t\t : [[TGTheme shared] groupedDestructiveColour];\n") > 0,
        "a row that is red only in one of its two states is still a red row")
    tree.ensure(#offenders_in(file, grouped
        .. "\t[TGIcons actionButtonInCell:cell title:title kind:TGActionButtonKindDestructive target:self action:@selector(go)];\n") == 0,
        "the red plate passes")
    tree.ensure(#offenders_in(file,
        "\tstyle:UITableViewStylePlain\n"
        .. "\tcell.textLabel.textColor = [[TGTheme shared] groupedDestructiveColour];\n") == 0,
        "a plain list is not the grouped settings look and is left alone")
    tree.ensure(#offenders_in(file, grouped
        .. '\tcell.detailTextLabel.text = action[@"value"];\n'
        .. "\tcell.textLabel.textColor = [[TGTheme shared] groupedDestructiveColour];\n") == 0,
        "a row that carries a value on its right is a variant row, not a plate, and keeps red text")
    print("lint-destructive-rows: self-test passed")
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
    local baseline = tree.baseline(positional[2] or "scripts/baselines/destructive-rows.txt")
    local entries = tree.texts(root)
    local grouped_classes = {}
    for _, entry in ipairs(entries) do
        if tree.contains_text(entry.text, GROUPED) then
            for name in pairs(tree.classes_in(entry.text)) do
                grouped_classes[name] = true
            end
        end
    end
    table.sort(entries, function(a, b) return a.path < b.path end)
    local found = {}
    for _, entry in ipairs(entries) do
        if not baseline[entry.path] then
            table.join2(found, offenders_in(entry.path, entry.text, grouped_classes))
        end
    end
    return tree.report("lint-destructive-rows", found,
        "every destructive action in a grouped list is the red plate, bar the sections the baseline names",
        "%d red row label(s)")
end

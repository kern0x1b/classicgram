import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local GROUPED = "UITableViewStyleGrouped"
local PLAIN = "UITableViewStylePlain"
local CELL_STYLE = [==[initWithStyle:UITableViewCellStyle(\w+)]==]
local TITLE_FONT = [==[\w[\w.]*\.textLabel\.font\s*=\s*\[UIFont systemFontOfSize:17\]]==]

local function offenders_in(file, text, skip_style_check)
    if not skip_style_check and (not tree.contains_text(text, GROUPED) or tree.contains_text(text, PLAIN)) then
        return {}
    end
    local found = {}
    for _, m in ipairs(regex.finditer(TITLE_FONT, text, "")) do
        local styles = regex.findall(CELL_STYLE, regex.slice(text, 0, m.start), "")
        local last = styles[#styles]
        if not (last and last ~= "Default" and last ~= "Value1") then
            found[#found + 1] = {path = file, line = tree.line_at(text, m.start),
                reason = "sets a grouped row's title in regular 17; the row of the 2013 client is bold 17, and regular 17 is the iOS 7 look this app is not"}
        end
    end
    return found
end

function self_test()
    local file = "src/Screens/Settings/TGExampleViewController.m"
    local grouped = "\tstyle:UITableViewStyleGrouped\n"
        .. '\tcell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"row"];\n'
    tree.ensure(#offenders_in(file, grouped .. "\tcell.textLabel.font = [UIFont systemFontOfSize:17];\n") > 0,
        "a regular 17 row title must be reported")
    tree.ensure(#offenders_in(file, grouped .. "\tcell.textLabel.font = [UIFont boldSystemFontOfSize:17];\n") == 0,
        "the bold 17 of the original passes")
    tree.ensure(#offenders_in(file,
        "\tstyle:UITableViewStyleGrouped\n"
        .. '\tcell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"row"];\n'
        .. "\tcell.textLabel.font = [UIFont systemFontOfSize:17];\n") == 0,
        "a two-line cell sizes its own text")
    tree.ensure(#offenders_in("src/Screens/ChatList/TGChatListViewController.m",
        "\tstyle:UITableViewStylePlain\n"
        .. '\tcell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"row"];\n'
        .. "\tcell.textLabel.font = [UIFont systemFontOfSize:17];\n") == 0,
        "a plain list is not the grouped settings look")
    print("lint-grouped-row-font: self-test passed")
    return 0
end

function main(args)
    if tree.has_flag(args, "--self-test") then
        return self_test()
    end
    local found = tree.grouped_offenders(tree.root_argument(args), offenders_in)
    return tree.report("lint-grouped-row-font", found,
        "every grouped row's title is the bold 17 of the original",
        "%d row title(s) in regular 17")
end

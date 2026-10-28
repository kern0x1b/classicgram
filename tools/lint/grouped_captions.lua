import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local TITLE_FOR_FOOTER = [==[^- \(NSString \*\)tableView:\(UITableView \*\)tableView\s*\n?\s*titleForFooterInSection:]==]
local TITLE_FOR_HEADER = [==[^- \(NSString \*\)tableView:\(UITableView \*\)tableView\s*\n?\s*titleForHeaderInSection:]==]
local VIEW_FOR_FOOTER = "viewForFooterInSection:"
local VIEW_FOR_HEADER = "viewForHeaderInSection:"
local GROUPED = "UITableViewStyleGrouped"

local function offenders_in_tree(entries)
    local by_class = {}
    for _, entry in ipairs(entries) do
        for name in pairs(tree.classes_in(entry.text)) do
            by_class[name] = by_class[name] or {}
            table.insert(by_class[name], entry.text)
        end
    end
    table.sort(entries, function(a, b) return a.path < b.path end)
    local found = {}
    for _, entry in ipairs(entries) do
        local parts = {}
        for name in pairs(tree.classes_in(entry.text)) do
            table.join2(parts, by_class[name] or {})
        end
        local grouped_somewhere = false
        for _, body in ipairs(parts) do
            grouped_somewhere = grouped_somewhere or tree.contains_text(body, GROUPED)
        end
        if grouped_somewhere then
            local whole = table.concat(parts, "\n")
            for _, check in ipairs({
                {TITLE_FOR_FOOTER, VIEW_FOR_FOOTER, "footer"},
                {TITLE_FOR_HEADER, VIEW_FOR_HEADER, "heading"},
            }) do
                local m = regex.search(check[1], entry.text, "m")
                if m and not tree.contains_text(whole, check[2]) then
                    found[#found + 1] = {path = entry.path, line = tree.line_at(entry.text, m.start),
                        reason = string.format("answers a grouped %s and leaves UIKit to draw it; the %s of this app is drawn by the theme", check[3], check[3])}
                end
            end
        end
    end
    return found
end

function self_test()
    local grouped = "@implementation TGExampleViewController\n\tstyle:UITableViewStyleGrouped\n"
    local footer = '- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {\n\treturn @"x";\n}\n'
    local drawn = '- (UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {\n\treturn nil;\n}\n'
    tree.ensure(#offenders_in_tree({{path = "a.m", text = grouped .. footer}}) > 0,
        "a grouped footer left to UIKit must be reported")
    tree.ensure(#offenders_in_tree({{path = "a.m", text = grouped .. footer .. drawn}}) == 0,
        "a footer the theme draws passes")
    tree.ensure(#offenders_in_tree({
        {path = "a.m", text = grouped .. footer},
        {path = "b.m", text = "@implementation TGExampleViewController (Rows)\n" .. drawn},
    }) == 0, "a category of the same class counts as the same screen")
    tree.ensure(#offenders_in_tree({
        {path = "a.m", text = "@implementation TGExampleViewController\n\tstyle:UITableViewStylePlain\n" .. footer},
    }) == 0, "a plain list keeps UIKit's own header and footer")
    print("lint-grouped-captions: self-test passed")
    return 0
end

function main(args)
    if tree.has_flag(args, "--self-test") then
        return self_test()
    end
    local found = offenders_in_tree(tree.texts(tree.root_argument(args)))
    return tree.report("lint-grouped-captions", found,
        "every heading and footer over a grouped list is drawn by the theme",
        "%d caption(s) left to UIKit")
end

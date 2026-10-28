import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local PLACEHOLDER = [==[(\w[\w.]*)\.placeholder\s*=]==]
local DECLARED = [==[UITextField\s*\*\s*_?(\w+)]==]
local FROM_ALERT = [==[UITextField\s*\*\s*(\w+)\s*=\s*\[\s*\w+\s+textFieldAtIndex:]==]
local ATTRIBUTED = [==[(\w[\w.]*)\.attributedPlaceholder\s*=]==]
local STYLED = [==[TGStyle(?:TextField|TextFieldOverDarkness|SearchField)\(]==]
local EXEMPT = {"src/Theme/", "src/Screens/Login/", "src/Screens/Search/", "src/Views/TGSearchBar", "src/Storage/TGPasscodeLock"}

local function exempt(file)
    return tree.contains_any(file, EXEMPT)
end

local function set_of(list)
    local set = {}
    for _, value in ipairs(list) do
        set[value] = true
    end
    return set
end

local function offenders_in(file, text)
    if exempt(file) then
        return {}
    end
    local found = {}
    for _, m in ipairs(regex.finditer(ATTRIBUTED, text, "")) do
        found[#found + 1] = {path = file, line = tree.line_at(text, m.start),
            reason = "paints a placeholder of its own; the colour of a placeholder in this app is decided once, in TGStyleTextField"}
    end
    if regex.search(STYLED, text, "") then
        return found
    end
    local declared = set_of(regex.findall(DECLARED, text, ""))
    for _, name in ipairs(regex.findall(FROM_ALERT, text, "")) do
        declared[name] = nil
    end
    for _, m in ipairs(regex.finditer(PLACEHOLDER, text, "")) do
        local receiver = regex.group(m, 1):match("([^.]*)$"):gsub("^_+", "")
        if declared[receiver] then
            found[#found + 1] = {path = file, line = tree.line_at(text, m.start),
                reason = "gives a field a placeholder and never styles it, so it keeps UIKit's pale grey rather than the placeholder colour of the original"}
        end
    end
    return found
end

function self_test()
    local file = "src/Screens/Settings/TGExampleViewController.m"
    local declared = "\tUITextField *field = [[UITextField alloc] init];\n"
    tree.ensure(#offenders_in(file, declared .. '\tfield.placeholder = TGL(@"A.B", @"Name");\n') > 0,
        "a placeholder that is never styled must be reported")
    tree.ensure(#offenders_in(file, '\tself.searchBar.placeholder = TGL(@"A.B", @"Search");\n') == 0,
        "a search bar is not a text field and carries the bar's own chrome")
    tree.ensure(#offenders_in(file, declared .. '\tfield.placeholder = TGL(@"A.B", @"Name");\n\tTGStyleTextField(field);\n') == 0,
        "a styled field passes")
    tree.ensure(#offenders_in(file,
        '\tfield.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"x" attributes:attributes];\n'
        .. "\tTGStyleTextField(field);\n") > 0,
        "a hand-painted placeholder is a defect even beside the shared style")
    tree.ensure(#offenders_in(file,
        "\tUITextField *field = [alert textFieldAtIndex:0];\n"
        .. '\tfield.placeholder = TGL(@"A.B", @"Number");\n') == 0,
        "the field inside a system alert is the alert's own, not a field this app draws")
    tree.ensure(#offenders_in("src/Screens/Login/TGLoginViewController+Chrome.m", '\tfield.placeholder = @"Phone";\n') == 0,
        "the login screens carry their own chrome and are left alone")
    print("lint-text-field-style: self-test passed")
    return 0
end

function main(args)
    if tree.has_flag(args, "--self-test") then
        return self_test()
    end
    local found = {}
    for _, file in ipairs(tree.walk(tree.root_argument(args))) do
        table.join2(found, offenders_in(file, tree.read(file)))
    end
    return tree.report("lint-text-field-style", found,
        "every field a screen puts a placeholder in is styled by TGStyleTextField", "%d unstyled field(s)")
end

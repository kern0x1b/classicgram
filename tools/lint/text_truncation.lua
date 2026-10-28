import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local OWNER = "src/Utilities/TGStringTruncation.m"
local HAND_ROLLED = [==[rangeOfComposedCharacterSequenceAtIndex:\s*0\s*\]]==]
local FIXED_CUT = [==[substringToIndex:\s*[0-9]+\s*\]]==]
local UI_DIRS = {"Screens", "Views"}
local ASCII_ONLY = {
    ["src/Screens/Chat/TGTranslationLanguageCode.m"] = true,
    ["src/Screens/Login/TGLoginViewController+Input.m"] = true,
}

local function parts_of(file)
    local parts = {}
    for part in file:gmatch("[^/]+") do
        parts[#parts + 1] = part
    end
    return parts
end

local function offenders_in(file, text)
    local found = {}
    if file == OWNER then
        return found
    end
    local parts = parts_of(file)
    local shows_ui = false
    for _, part in ipairs(parts) do
        shows_ui = shows_ui or table.contains(UI_DIRS, part)
    end
    for number, line in ipairs(tree.split(text)) do
        if regex.search(HAND_ROLLED, line, "") then
            found[#found + 1] = {path = file, line = number,
                reason = "takes a first character by hand instead of calling TGStringTruncation"}
        elseif regex.search(FIXED_CUT, line, "") and shows_ui and not ASCII_ONLY[file] then
            found[#found + 1] = {path = file, line = number,
                reason = "cuts visible text at a fixed unit, which can halve a surrogate pair"}
        end
    end
    return found
end

function self_test()
    local view = "src/Views/TGStickerPanelView+Tabs.m"
    tree.ensure(#offenders_in(view, "\treturn [[title substringToIndex:3] uppercaseString];\n") > 0,
        "a fixed cut of visible text must be reported")
    tree.ensure(#offenders_in(view, "\treturn [TGSafeSubstringToIndex(title, 3) uppercaseString];\n") == 0,
        "the shared helper must pass")
    tree.ensure(#offenders_in("src/Wire/Flatten/TGFlattenPremium.m",
        "\tNSRange first = [tag rangeOfComposedCharacterSequenceAtIndex:0];\n") > 0,
        "a hand-rolled first character must be reported anywhere in src")
    tree.ensure(#offenders_in(OWNER,
        "\tNSRange first = [string rangeOfComposedCharacterSequenceAtIndex:0];\n") == 0,
        "the helper itself is where that call belongs")
    tree.ensure(#offenders_in("src/Views/TGStickerPanelView+Tabs.m",
        "\tNSRange last = [text rangeOfComposedCharacterSequenceAtIndex:text.length - 1];\n") == 0,
        "a backspace over the last character is a different job")
    tree.ensure(#offenders_in("src/TDLibClient/TGClient+Bots.m", "\tname = [name substringToIndex:4];\n") == 0,
        "a wire-format cut outside the screens is not visible text")
    print("lint-text-truncation: self-test passed")
    return 0
end

function main(args)
    if tree.has_flag(args, "--self-test") then
        return self_test()
    end
    local found = {}
    for _, file in ipairs(tree.walk(tree.root_argument(args), nil, {})) do
        table.join2(found, offenders_in(file, tree.read(file)))
    end
    return tree.report("lint-text-truncation", found,
        "every string is cut through TGStringTruncation", "%d hand-rolled cut(s)")
end

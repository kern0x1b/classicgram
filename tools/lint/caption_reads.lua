import("tree", {rootdir = os.scriptdir()})

local READ = [[content\[@"caption"\]|\(\s*content\s*,\s*@"caption"\s*\)]]
local GUARDS = {"TGMediaContentDisappears", "TGMessageDisappears", "TGSavedPreview",
    "TGDisappearingMediaLabel", "TGSharedMediaShowsContent", "TGSharedMediaShowsMessage", '@"is_secret"'}
local ALLOWED = {["src/Wire/Flatten/TGFlattenMessageContent.m"] = true, ["src/Wire/Flatten/TGServiceNotificationAlert.m"] = true}

local function offenders_in(file, text)
    if ALLOWED[file] or tree.contains_any(text, GUARDS) then return {} end
    return tree.hits(file, text, READ, "reads a caption for display without ever asking whether the content disappears")
end

function self_test()
    local screen = "src/Screens/Search/TGSearchViewController+ScopeBar.m"
    tree.ensure(#offenders_in(screen, '\tNSString *text = content[@"caption"][@"text"];\n') > 0,
        "a bare caption read must be reported")
    tree.ensure(#offenders_in(screen,
        '\tif (TGMediaContentDisappears(content))\n\t\treturn label;\n'
        .. '\tNSString *text = content[@"caption"][@"text"];\n') == 0,
        "a file that asks the question first passes")
    tree.ensure(#offenders_in(screen,
        '\tif ([content[@"is_secret"] boolValue])\n\t\treturn label;\n'
        .. '\tNSString *text = TGNotifString(content, @"caption");\n') == 0,
        "so does one that reads the push payload's own secret flag")
    tree.ensure(#offenders_in("src/Wire/Flatten/TGFlattenMessageContent.m",
        '\tinfo[@"caption"] = content[@"caption"];\n') == 0,
        "the media-info builder hands the caption to a viewer that draws it once")
    tree.ensure(#offenders_in(screen, '\trequest[@"caption"] = text;\n') == 0,
        "writing a caption into a request is not reading one")
end

function main(args)
    return tree.report("lint-caption-reads", tree.scan(tree.root_argument(args), offenders_in),
        "every caption shown to someone is checked for disappearing media first",
        "%d unguarded caption read(s)")
end

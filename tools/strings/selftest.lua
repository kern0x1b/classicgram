local catalogue = import("catalogue", {rootdir = os.scriptdir()})
local generate = import("generate", {rootdir = os.scriptdir()})
local prune = import("prune", {rootdir = os.scriptdir()})
local specifiers = import("specifiers", {rootdir = os.scriptdir()})
local strings_file = import("strings_file", {rootdir = os.scriptdir()})

local checks, failures = 0, 0

local function check(condition, label)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        io.write("FAIL " .. label .. "\n")
    end
end

local function raises(action)
    local failed = false
    try {
        function ()
            action()
        end,
        catch {
            function ()
                failed = true
            end
        }
    }
    return failed
end

local function table_of(text)
    return catalogue.build(strings_file.parse(text, "fixture.strings"))
end

local ENGLISH = table_of([[
"Chat.Title" = "Chat";
"Chat.Typing" = "%@ is typing";
"Chat.Count_1" = "1 chat";
"Chat.Count_any" = "%d chats";
"Gift.Plain" = "Gift for %1$@ from %2$@";
"Gift.Named" = "Gift from %2$@ to %1$@";
"Discount" = "Save 50%%";
"Price.Text" = "You receive %1$@%% of the fee";
"Passcode.Lock" = "Lock after %ld minutes";
"Multiline" = "first line
second line";
]])

check(#ENGLISH.problems == 0, "the English fixture is consistent")
check(ENGLISH.by_key["Chat.Count"].kind == "plural", "a _1 and _any pair makes a plural family")
check(ENGLISH.by_key["Chat.Count_1"].kind == "member", "a plural form is a member of its family")
check(ENGLISH.by_key["Chat.Title"].kind == "plain", "a key without specifiers is plain")
check(ENGLISH.by_key["Chat.Typing"].kind == "format", "a key with a specifier is a format")
check(ENGLISH.by_key["Chat.Typing"].types[1] == "NSString *", "%@ takes an NSString pointer")
check(ENGLISH.by_key["Passcode.Lock"].types[1] == "long", "%ld takes a long")
check(ENGLISH.by_key["Discount"].kind == "format" and #ENGLISH.by_key["Discount"].types == 0,
    "a percent-only key is a format with no arguments")
check(ENGLISH.by_key["Gift.Named"].types[2] == "NSString *", "numbered arguments keep their own index")
check(ENGLISH.values["Multiline"] == "first line\nsecond line", "a value may span lines")
check(ENGLISH.by_key["Chat.Typing"].name == "TGStr_Chat_Typing", "dots become underscores in the accessor name")

local function table_problems(text)
    return table_of(text).problems
end

check(#table_problems('"A.Pair_1" = "one";\n') == 1, "a plural form without its partner is reported")
check(#table_problems('"A.Mixed" = "%1$@ and %@";\n') == 1, "numbered and plain specifiers in one value are reported")
check(#table_problems('"A.Stray" = "%1$@% of the fee";\n') == 1, "a bare percent sign that reads as %o is reported")
check(#table_problems('"A.Gap" = "%2$@";\n') == 1, "a numbered argument with a missing predecessor is reported")
check(#table_problems('"A.Count_1" = "%02d";\n"A.Count_any" = "%02d";\n') == 2,
    "a plural form may hold only the bare count")
check(#table_problems('"A.Clash.B" = "x";\n"A.Clash_B" = "y";\n') == 1, "two keys with one accessor name are reported")

check(raises(function () strings_file.parse('"A" = "x"\n', "t") end), "a missing semicolon is an error")
check(raises(function () strings_file.parse('"A" = "x";\n"A" = "y";\n', "t") end), "a duplicate key is an error")
check(raises(function () strings_file.parse('"A" = "\\u00d7";\n', "t") end), "a unicode escape is an error")
check(raises(function () strings_file.parse('"A" = "a\\\\nb";\n', "t") end), "a doubled backslash is an error")
check(strings_file.parse('"A" = "a\\nb\\"c";\n', "t").values["A"] == 'a\nb"c', "escapes decode")
check(raises(function () strings_file.parse('A = "x";\n', "t") end), "an unquoted key is an error")

local specs = specifiers.parse("%1$@ x %2$ld y %%")
check(#specs == 2 and specs[1].index == 1 and specs[2].type == "long", "numbered and long specifiers parse")
check(specifiers.parse("100%% done") ~= nil and #specifiers.parse("100%% done") == 0, "%% is not a specifier")
check(specifiers.parse("%0 yükleniyor") == nil, "a percent sign that reads as an unknown conversion is refused")
check(specifiers.parse("%") == nil, "a trailing percent sign is refused")
check(specifiers.arguments(specifiers.parse("%d and %d"))[2] == "int", "plain arguments follow their order")
check(specifiers.arguments(specifiers.parse("%2$@ %1$lu"))[1] == "unsigned long", "numbered arguments follow their index")
check(specifiers.arguments(specifiers.parse("%1$@ %1$d")) == nil, "one number used for two types is refused")

local header = generate.render_header(ENGLISH)
check(header:find("static inline NSString *TGStr_Chat_Title(void) {\n\treturn TGLocalizedString(@\"Chat.Title\");\n}\n", 1, true) ~= nil,
    "a plain accessor returns the localized string")
check(header:find("static inline NSString *TGStr_Chat_Typing(NSString *arg1) {\n\treturn [NSString stringWithFormat:TGLocalizedString(@\"Chat.Typing\"), arg1];\n}\n", 1, true) ~= nil,
    "a format accessor takes an NSString argument per %@")
check(header:find("static inline NSString *TGStr_Passcode_Lock(long arg1) {", 1, true) ~= nil,
    "a format accessor takes the C type of its specifier")
check(header:find("static inline NSString *TGStrFormat_Chat_Typing(void) {\n\treturn TGLocalizedString(@\"Chat.Typing\");\n}\n", 1, true) ~= nil,
    "a format key also has a raw accessor that returns its format")
check(header:find("static inline NSString *TGStr_Chat_Count(NSInteger count) {\n\treturn TGLocalizedPlural(@\"Chat.Count\", count);\n}\n", 1, true) ~= nil,
    "a plural accessor takes the count")
check(header:find("TGStr_Chat_Count_1", 1, true) == nil, "a plural form has no accessor of its own")
check(header:find("static inline NSString *TGStr_Discount(void) {\n\treturn TGLocalizedLiteralPercent(TGLocalizedString(@\"Discount\"));\n}\n", 1, true) ~= nil,
    "a percent-only key writes its percent signs through its accessor")

local german = strings_file.parse('"Chat.Typing" = "%d tippt";\n"Chat.Title" = "Chat";\n"Gone" = "x";\n', "de.strings")
local problems = generate.check_translation(ENGLISH, "de", german)
local function reported(text)
    for _, problem in ipairs(problems) do
        if problem:find(text, 1, true) then
            return true
        end
    end
    return false
end
check(reported("Gone: is not a key of the English table"), "a translation key the English table lacks is reported")
check(reported("Chat.Typing: takes 1 argument(s) where English takes 1"), "a translation with the wrong arguments is reported")
check(reported("Chat.Count_1: is missing"), "a key that a translation lacks is reported")
check(generate.untranslated_listing(ENGLISH, strings_file.parse('"Chat.Title" = "Chat";\n"Chat.Typing" = "%@ tippt";\n', "x")) == "Chat.Title\n",
    "a translation whose text equals the English text is listed as untranslated, and no other key")

check(catalogue.accessor_name("A.B.C") == "TGStr_A_B_C", "accessor names replace every dot")

local pruned, pruned_keys = prune.prune_table('"Keep" = "1";\n"Gone" = "2";\n"Also" =\n"three";\n', "fixture.strings", {Keep = true, Also = true})
check(pruned == '"Keep" = "1";\n"Also" =\n"three";\n', "pruning a table keeps the entries it is asked to keep, exactly as written")
check(#pruned_keys == 1 and pruned_keys[1] == "Gone", "pruning a table reports the keys it removed")
pruned, pruned_keys = prune.prune_table('"Keep" = "1";\n"Gone" =\n"two";\n"Last" = "3";\n', "fixture.strings", {Keep = true, Last = true})
check(pruned == '"Keep" = "1";\n"Last" = "3";\n', "pruning removes a value that spans lines whole")
check(#pruned_keys == 1 and pruned_keys[1] == "Gone", "a removed entry that spans lines is reported once")
pruned, pruned_keys = prune.prune_table('"Keep" = "1";\n"Gone" = "2";\n', "fixture.strings", {Keep = true})
check(pruned == '"Keep" = "1";\n', "pruning the last entry leaves the table ending in a newline")

local listing, listed = prune.prune_listing("Chat.Title\nGone\n\nChat.Typing\n", {["Chat.Title"] = true, ["Chat.Typing"] = true})
check(listing == "Chat.Title\n\nChat.Typing\n", "pruning a listing keeps its kept keys and its blank lines in order")
check(#listed == 1 and listed[1] == "Gone", "pruning a listing reports the keys it removed")

print(string.format("strings: %d check(s), %d failure(s)", checks, failures))
if failures > 0 then
    raise("%s", "strings self-test failed")
end

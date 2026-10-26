import("describe", {rootdir = os.scriptdir()})
import("emit", {rootdir = os.scriptdir()})

local ENGLISH = describe.english_table([[
"Device.Copied" = "copied";
"Device.Features" = "Features";
"Device.Forget" = "Forget \"this\" device";
"Device.Hardware" = "Hardware";
"Device.Model" = "Model";
"Device.Tier" = "Tier";
]])

local checks = 0
local failures = 0

local function check(condition, label)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        print("FAIL " .. label)
    end
end

local function attempt(name, source)
    local model, message = nil, nil
    try {
        function ()
            model = describe.screen(name, source, ENGLISH)
        end,
        catch {
            function (errors)
                message = tostring(errors)
            end
        }
    }
    return model, message
end

local function refuses(label, name, source, fragments)
    local model, message = attempt(name, source)
    local ok = model == nil and message ~= nil
    for _, fragment in ipairs(fragments) do
        ok = ok and message ~= nil and string.find(message, fragment, 1, true) ~= nil
    end
    check(ok, label .. " -> " .. tostring(message) .. " / " .. tostring(model ~= nil))
end

local function accepts(label, name, source)
    local model, message = attempt(name, source)
    check(model ~= nil, label .. " -> " .. tostring(message))
    return model
end

local function base()
    return {
        style = "grouped",
        title = {key = "Device.Model", fallback = "Model"},
        copied = {key = "Device.Copied", fallback = "copied"},
        fidelity = {separator = "grouped", alignment = "system", link_highlight = "system", appear = "reload"},
        sections = {
            {
                id = "hardware",
                header = {key = "Device.Hardware", fallback = "Hardware"},
                rows = {
                    {id = "model", kind = "value", title = {key = "Device.Model", fallback = "Model"},
                        value = "modelName", copy = true},
                },
            },
        },
    }
end

local function first_row(source)
    return source.sections[1].rows[1]
end

local function full()
    return {
        style = "grouped",
        title = {key = "Device.Model", fallback = "Model"},
        copied = {key = "Device.Copied", fallback = "copied"},
        fidelity = {separator = "grouped", alignment = "system", link_highlight = "system", appear = "reload"},
        sections = {
            {
                id = "general",
                header = {key = "Device.Hardware", fallback = "Hardware"},
                footer = {source = "featuresFooter"},
                rows = {
                    {id = "model", kind = "value", title = {key = "Device.Model", fallback = "Model"},
                        value = "modelName", copy = true},
                    {id = "notify", kind = "switch", title = {key = "Device.Tier", fallback = "Tier"},
                        on = "isNotifying", action = "setNotifying:"},
                    {id = "open", kind = "disclosure", title = {key = "Device.Tier", fallback = "Tier"},
                        value = "detailText", action = "openDetails"},
                    {id = "log", kind = "action", title = {key = "Device.Tier", fallback = "Tier"},
                        action = "logIn", enabled = "canLogIn"},
                    {id = "delete", kind = "destructive", title = {key = "Device.Forget", fallback = "Forget \"this\" device"},
                        action = "forget"},
                },
            },
            {
                id = "features",
                footer = {source = "featuresFooter"},
                dynamic = "capabilityRows",
            },
        },
    }
end

local model = accepts("a screen with every row kind is accepted", "device", full())
if model then
    local header = emit.header(model)
    local implementation = emit.implementation(model)
    check(model.class == "TGDeviceScreen" and model.source == "TGDeviceScreenSource" and model.build == "TGDeviceScreenBuild",
        "the class, source protocol and build function are named from the file")
    check(#model.sections == 2 and model.blocks, "two sections and action blocks are recorded")
    for _, declaration in ipairs({"- (void)setNotifying:(BOOL)on;", "- (BOOL)isNotifying;", "- (void)openDetails;",
        "- (NSString *)detailText;", "- (BOOL)canLogIn;", "- (void)logIn;", "- (void)forget;",
        "- (NSArray *)capabilityRows;", "- (NSString *)featuresFooter;"}) do
        check(string.find(header, declaration, 1, true) ~= nil, "the protocol declares " .. declaration)
    end
    for _, fragment in ipairs({"changed:^(BOOL on) { [weakSource setNotifying:on]; }",
        'destructiveRowWithIdentifier:@"delete" title:TGL(@"Device.Forget", @"Forget \\"this\\" device") enabled:YES action:^{ [weakSource forget]; }]',
        "enabled:[source canLogIn]", "footer:[source featuresFooter]", "[featuresSection addRows:[source capabilityRows]]",
        "__weak id<TGDeviceScreenSource> weakSource = source;"}) do
        check(string.find(implementation, fragment, 1, true) ~= nil, "the implementation contains " .. fragment)
    end
end

local plain = accepts("a screen without actions takes no weak source", "saved_messages", base())
if plain then
    check(plain.class == "TGSavedMessagesScreen" and plain.stem == "savedMessages" and not plain.blocks,
        "snake case file names become Pascal class names and camel stems")
    check(string.find(emit.implementation(plain), "weakSource", 1, true) == nil,
        "no weakSource is declared when no row carries an action")
    check(string.find(emit.implementation(plain), 'TGL(@"Device.Model", @"Model")', 1, true) ~= nil,
        "localized titles are emitted through TGL with their fallback")
end

check(describe.english_table('"A.B" = "say \\"hi\\"";\n')["A.B"] == 'say "hi"', "English strings unescape quotes")

refuses("a title with no fallback is refused", "device", (function ()
    local source = base()
    first_row(source).title = {key = "Device.Model"}
    return source
end)(), {"screen 'device', row 'model' title", "has no fallback"})

refuses("a fallback that differs from English is refused", "device", (function ()
    local source = base()
    first_row(source).title = {key = "Device.Model", fallback = "Modle"}
    return source
end)(), {"screen 'device', row 'model' title", "is not the English text 'Model'"})

refuses("a key missing from Localizable.strings is refused", "device", (function ()
    local source = base()
    first_row(source).title = {key = "Device.Nope", fallback = "Nope"}
    return source
end)(), {"row 'model'", "is not in Localizable.strings"})

refuses("a destructive row that shows a value is refused", "device", (function ()
    local source = full()
    source.sections[1].rows[5].value = "modelName"
    return source
end)(), {"screen 'device', row 'delete'", "red plate"})

refuses("a switch row without an action selector is refused", "device", (function ()
    local source = full()
    source.sections[1].rows[2].action = nil
    return source
end)(), {"screen 'device', row 'notify'", "has no action selector"})

refuses("a switch action must be a setter", "device", (function ()
    local source = full()
    source.sections[1].rows[2].action = "setNotifying"
    return source
end)(), {"row 'notify'", "a setter taking one BOOL"})

refuses("an action row may not take an argument", "device", (function ()
    local source = full()
    source.sections[1].rows[4].action = "logIn:"
    return source
end)(), {"row 'log'", "no argument"})

refuses("a destructive row without an action is refused", "device", (function ()
    local source = full()
    source.sections[1].rows[5].action = nil
    return source
end)(), {"row 'delete'", "has no action selector"})

refuses("a copyable row needs the copied text", "device", (function ()
    local source = base()
    source.copied = nil
    return source
end)(), {"row 'model'", "needs the screen's copied text"})

refuses("a copied text needs a copyable row", "device", (function ()
    local source = base()
    first_row(source).copy = nil
    return source
end)(), {"no row copies"})

refuses("an unknown row kind is refused", "device", (function ()
    local source = base()
    first_row(source).kind = "toggle"
    return source
end)(), {"row 'model'", "kind must be one of"})

refuses("a field the row kind does not take is refused", "device", (function ()
    local source = full()
    source.sections[1].rows[1].enabled = "canLogIn"
    return source
end)(), {"row 'model'", "unknown field 'enabled'"})

refuses("a repeated row id is refused", "device", (function ()
    local source = full()
    source.sections[1].rows[2].id = "model"
    return source
end)(), {"row 'model'", "used twice"})

refuses("a selector used as a getter and an action is refused", "device", (function ()
    local source = full()
    source.sections[1].rows[4].action = "modelName"
    return source
end)(), {"selector 'modelName'", "is used as a text getter and as an action"})

refuses("a plain table style is refused", "device", (function ()
    local source = base()
    source.style = "plain"
    return source
end)(), {"style must be \"grouped\""})

refuses("an unknown screen field is refused", "device", (function ()
    local source = base()
    source.colour = "red"
    return source
end)(), {"screen 'device': unknown field 'colour'"})

refuses("a file name that is not snake case is refused", "Device", base(), {"must be lower snake case"})

refuses("a screen without a title is refused", "device", (function ()
    local source = base()
    source.title = nil
    return source
end)(), {"screen 'device' title", "localized text must be a table"})

refuses("a section with neither rows nor dynamic is refused", "device", (function ()
    local source = base()
    source.sections[1].rows = nil
    return source
end)(), {"section 'hardware'", "has no rows"})

refuses("a section with rows and dynamic is refused", "device", (function ()
    local source = base()
    source.sections[1].dynamic = "capabilityRows"
    return source
end)(), {"section 'hardware'", "either rows or dynamic"})

refuses("a repeated section id is refused", "device", (function ()
    local source = base()
    table.insert(source.sections, {id = "hardware", rows = {{id = "tier", kind = "value",
        title = {key = "Device.Tier", fallback = "Tier"}, value = "tierName"}}})
    return source
end)(), {"section 'hardware'", "used twice"})

check(string.find(emit.header(describe.screen("device", full(), ENGLISH)), "- (void)forget;", 1, true) ~= nil,
    "the destructive action is declared as a plain void selector")

local function with_row(row)
    local source = base()
    source.copied = nil
    source.sections[1].rows[1] = row
    return source
end

local function with_link(tone, action)
    return with_row({id = "open", kind = "link", title = {key = "Device.Tier", fallback = "Tier"}, tone = tone, action = action})
end

local link = accepts("a link row takes an accent tone and an action", "device", with_link("accent", "openTier"))
if link then
    check(link.sections[1].rows[1].tone == "Accent", "the accent tone is recorded as the enum name")
    check(string.find(emit.implementation(link),
        '[TGTableRow linkRowWithIdentifier:@"open" title:TGL(@"Device.Tier", @"Tier") tone:TGTableRowToneAccent action:^{ [weakSource openTier]; }]',
        1, true) ~= nil, "a link row is emitted as a link row with its tone and block")
    check(string.find(emit.header(link), "- (void)openTier;", 1, true) ~= nil, "a link action is declared as a plain void selector")
end

local info = accepts("a link row takes an info tone", "device", with_link("info", "openTier"))
if info then
    check(info.sections[1].rows[1].tone == "Info", "the info tone is recorded as the enum name")
end

refuses("a link row without a tone is refused", "device", with_link(nil, "openTier"), {"row 'open'", "needs a tone"})
refuses("a link row styled destructive is refused", "device", with_link("destructive", "openTier"),
    {"row 'open'", "a destructive action is the red plate, not a text link"})
refuses("a link row with an unknown tone is refused", "device", with_link("red", "openTier"),
    {"row 'open'", "tone must be accent or info, got 'red'"})
refuses("a link row without an action is refused", "device", with_link("accent", nil), {"row 'open'", "has no action selector"})
refuses("a link action may not take an argument", "device", with_link("accent", "openTier:"), {"row 'open'", "no argument"})
refuses("a destructive row styled as a normal one is refused", "device", with_row({id = "delete", kind = "destructive",
    title = {key = "Device.Forget", fallback = "Forget \"this\" device"}, action = "forget", tone = "accent"}),
    {"row 'delete'", "cannot take a tone", "cannot be styled as a normal row"})
refuses("a plate action row styled destructive is refused", "device", with_row({id = "go", kind = "action",
    title = {key = "Device.Tier", fallback = "Tier"}, action = "go", tone = "destructive"}),
    {"row 'go'", "only a link row takes a tone"})
refuses("a switch row without a change selector is refused", "device", with_row({id = "notify", kind = "switch",
    title = {key = "Device.Tier", fallback = "Tier"}, on = "isNotifying"}), {"row 'notify'", "has no action selector"})

local hidden = accepts("a row may be shown by a BOOL getter", "device", with_row({id = "model", kind = "value",
    title = {key = "Device.Model", fallback = "Model"}, value = "modelName", visible = "showModel"}))
if hidden then
    check(string.find(emit.implementation(hidden), "if ([source showModel]) [hardwareSection addRow:", 1, true) ~= nil,
        "a hidden row is added only when its getter says so")
    check(string.find(emit.header(hidden), "- (BOOL)showModel;", 1, true) ~= nil, "a visibility getter is declared as a BOOL getter")
end

local hiddenSection = accepts("a section may be shown by a BOOL getter", "device", (function ()
    local source = base()
    source.sections[1].visible = "showHardware"
    return source
end)())
if hiddenSection then
    check(string.find(emit.implementation(hiddenSection), "if ([source showHardware]) [screen addSection:hardwareSection];", 1, true) ~= nil,
        "a hidden section is added only when its getter says so")
end

refuses("a visibility selector that is not a getter is refused", "device", with_row({id = "model", kind = "value",
    title = {key = "Device.Model", fallback = "Model"}, value = "modelName", visible = "setShown:"}),
    {"row 'model'", "visible must name a BOOL getter"})
refuses("a visibility getter used as a text getter elsewhere is refused", "device", (function ()
    local source = base()
    table.insert(source.sections[1].rows, {id = "tier", kind = "value", title = {key = "Device.Tier", fallback = "Tier"},
        value = "tierName", visible = "modelName"})
    return source
end)(), {"selector 'modelName' is used as a text getter and as a BOOL getter"})

local fidelity_model = accepts("a screen states each fidelity setting by name", "device", full())
if fidelity_model then
    check(fidelity_model.fidelity.separator == "TGTableSeparatorGrouped" and fidelity_model.fidelity.alignment == "TGTableAlignmentSystem"
        and fidelity_model.fidelity.link_highlight == "TGTableLinkHighlightSystem" and fidelity_model.fidelity.appear == "TGTableAppearReload",
        "the four fidelity settings are recorded as the generated enum names")
    check(string.find(emit.implementation(fidelity_model),
        "fidelity:TGTableFidelityMake(TGTableSeparatorGrouped, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearReload)];",
        1, true) ~= nil, "the screen is built with its fidelity expression")
end

refuses("a screen without fidelity is refused", "device", (function ()
    local source = base()
    source.fidelity = nil
    return source
end)(), {"screen 'device'", "must state its fidelity, how each setting matches the original"})

refuses("a fidelity that is not a table is refused", "device", (function ()
    local source = base()
    source.fidelity = "grouped"
    return source
end)(), {"screen 'device': fidelity must be a table of separator, alignment, link_highlight and appear"})

refuses("an unknown fidelity setting is refused", "device", (function ()
    local source = base()
    source.fidelity.colour = "red"
    return source
end)(), {"screen 'device' fidelity: unknown field 'colour'"})

refuses("a fidelity setting that is not stated is refused", "device", (function ()
    local source = base()
    source.fidelity.appear = nil
    return source
end)(), {"screen 'device' fidelity: appear must be stated"})

refuses("a fidelity value outside its choices is refused", "device", (function ()
    local source = base()
    source.fidelity.separator = "red"
    return source
end)(), {"screen 'device' fidelity: separator must be grouped or system, got 'red'"})

refuses("a white link highlight needs a link row", "device", (function ()
    local source = base()
    source.fidelity.link_highlight = "white"
    return source
end)(), {"screen 'device': a white link highlight needs a link row, the highlight of the original"})

local whiteLink = accepts("a white link highlight with a link row is accepted", "device", (function ()
    local source = full()
    source.fidelity.link_highlight = "white"
    table.insert(source.sections[1].rows, {id = "link", kind = "link", title = {key = "Device.Tier", fallback = "Tier"},
        tone = "accent", action = "openTier"})
    return source
end)())
if whiteLink then
    check(string.find(emit.implementation(whiteLink), "TGTableLinkHighlightWhite, TGTableAppearReload)];", 1, true) ~= nil,
        "a white link highlight is emitted as the white setting")
end

local sourcedTitle = accepts("a screen title may come from the data source", "device", (function ()
    local source = base()
    source.title = {source = "screenTitle"}
    return source
end)())
if sourcedTitle then
    check(string.find(emit.implementation(sourcedTitle), "screenWithTitle:[source screenTitle]", 1, true) ~= nil,
        "a sourced title is emitted as the data source's text")
    check(string.find(emit.header(sourcedTitle), "- (NSString *)screenTitle;", 1, true) ~= nil,
        "a sourced title is declared as a text getter")
end

refuses("a title source that is not a getter is refused", "device", (function ()
    local source = base()
    source.title = {source = "setShown:"}
    return source
end)(), {"screen 'device' title: source must name a method of the data source, got 'setShown:'"})

refuses("a title source with a localization key is refused", "device", (function ()
    local source = base()
    source.title = {source = "screenTitle", key = "Device.Model"}
    return source
end)(), {"screen 'device' title: unknown field 'key'"})

local closing = accepts("a screen may close with a Done button", "device", (function ()
    local source = base()
    source.done = true
    return source
end)())
if closing then
    check(closing.closes == true, "a Done screen records its flag")
    check(string.find(emit.implementation(closing), "\tscreen.closesWithDone = YES;\n", 1, true) ~= nil,
        "a Done screen is built with closesWithDone set")
end

local staying = accepts("a screen may state done false", "device", (function ()
    local source = base()
    source.done = false
    return source
end)())
if staying then
    check(string.find(emit.implementation(staying), "closesWithDone", 1, true) == nil,
        "a screen that does not close with Done sets no flag")
end

check(string.find(emit.implementation(plain), "closesWithDone", 1, true) == nil,
    "a screen that does not state done sets no flag")

refuses("done must be true or false", "device", (function ()
    local source = base()
    source.done = "yes"
    return source
end)(), {"screen 'device': done must be true or false, got 'yes'"})

refuses("done takes no sections or rows of its own", "device", (function ()
    local source = base()
    source.done = {title = {key = "Common.Done", fallback = "Done"}}
    return source
end)(), {"screen 'device': done must be true or false"})

if failures > 0 then
    raise(string.format("screens self-test: %d of %d check(s) failed", failures, checks))
end
print(string.format("screens self-test passed: %d check(s)", checks))

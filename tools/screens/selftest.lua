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

if failures > 0 then
    raise(string.format("screens self-test: %d of %d check(s) failed", failures, checks))
end
print(string.format("screens self-test passed: %d check(s)", checks))

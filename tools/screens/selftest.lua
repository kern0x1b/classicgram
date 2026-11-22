import("describe", {rootdir = os.scriptdir()})
import("emit", {rootdir = os.scriptdir()})
import("library", {rootdir = os.scriptdir()})
import("registry", {rootdir = os.scriptdir()})
import("hierarchy", {rootdir = os.scriptdir()})

local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local LIBRARY = library.load_library(ROOT)
library.add_fixtures(LIBRARY, ROOT)
local PRESETS = describe.fidelity_presets(LIBRARY.tokens.fidelity)
local TYPES = describe.type_index(io.readfile(path.join(ROOT, "tdlib", "td_api.tl")))
local ENGLISH = describe.english_table([[
"AuthSessions.View.Device" = "Device";
"Common.Done" = "Done";
"Device.Copied" = "copied";
"Device.Features" = "Features";
"Device.Forget" = "Forget \"this\" device";
"Device.Hardware" = "Hardware";
"Device.Minimum" = "You must be at least %ld years old.";
"Device.Model" = "Model";
"Device.Name" = "Hello %@";
"Device.Pair" = "%1$@ with %2$@";
"Device.Tier" = "Tier";
]])
local REAL_ENGLISH = describe.english_table(io.readfile(path.join(ROOT, "src", "Resources", "Localization", "en.lproj", "Localizable.strings")))

local SCRATCH = path.join(ROOT, "build", "scratch", "screens_selftest")
local scratch_count = 0

local function scratch(text)
    scratch_count = scratch_count + 1
    os.mkdir(SCRATCH)
    local file = path.join(SCRATCH, "case_" .. scratch_count .. ".lua")
    io.writefile(file, text)
    return file
end

local checks = 0
local failures = 0

local function check(condition, label)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        print("FAIL " .. label)
    end
end

local function attempt(run)
    local value, message = nil, nil
    try {
        function ()
            value = run()
        end,
        catch {
            function (errors)
                message = tostring(errors)
            end
        }
    }
    return value, message
end

local function refuses_run(label, run, fragments)
    local value, message = attempt(run)
    local ok = value == nil and message ~= nil
    for _, fragment in ipairs(fragments) do
        ok = ok and message ~= nil and string.find(message, fragment, 1, true) ~= nil
    end
    check(ok, label .. " -> " .. tostring(message) .. " / " .. tostring(value ~= nil))
end

local function accepts_run(label, run)
    local value, message = attempt(run)
    check(value ~= nil, label .. " -> " .. tostring(message))
    return value
end

local function screen_run(name, source)
    return function ()
        return describe.screen(name, source, ENGLISH, PRESETS, TYPES)
    end
end

local function refuses(label, name, source, fragments)
    refuses_run(label, screen_run(name, source), fragments)
end

local function accepts(label, name, source)
    return accepts_run(label, screen_run(name, source))
end

local function base()
    return {
        style = "grouped",
        title = {key = "Device.Model"},
        copied = {key = "Device.Copied"},
        fidelity = "device_info",
        sections = {
            {
                id = "hardware",
                header = {key = "Device.Hardware"},
                rows = {
                    {id = "model", kind = "value", title = {key = "Device.Model"}, value = "modelName", copy = true},
                },
            },
        },
    }
end

local function full()
    return {
        style = "grouped",
        title = {key = "Device.Model"},
        copied = {key = "Device.Copied"},
        fidelity = "device_info",
        sections = {
            {
                id = "general",
                header = {key = "Device.Hardware"},
                footer = {source = "featuresFooter"},
                rows = {
                    {id = "model", kind = "value", title = {key = "Device.Model"}, value = "modelName", copy = true},
                    {id = "notify", kind = "switch", title = {key = "Device.Tier"}, on = "isNotifying", action = "setNotifying:"},
                    {id = "open", kind = "disclosure", title = {key = "Device.Tier"}, value = "detailText", action = "openDetails"},
                    {id = "log", kind = "action", title = {key = "Device.Tier"}, action = "logIn", enabled = "canLogIn"},
                    {id = "delete", kind = "destructive", title = {key = "Device.Forget"}, action = "forget"},
                },
            },
            {
                id = "features",
                header = {key = "Device.Features"},
                footer = {source = "featuresFooter"},
                dynamic = "capabilityRows",
            },
        },
    }
end

local function first_row(source)
    return source.sections[1].rows[1]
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
        'destructiveRowWithIdentifier:@"delete" title:TGStr_Device_Forget() enabled:YES action:^{ [weakSource forget]; }]',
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
    check(string.find(emit.implementation(plain), 'TGStr_Device_Model()', 1, true) ~= nil,
        "localized titles are emitted through their generated accessors")
end

check(describe.english_table('"A.B" = "say \\"hi\\"";\n')["A.B"] == 'say "hi"', "English strings unescape quotes")

refuses("a text with a fallback is refused", "device", (function ()
    local source = base()
    first_row(source).title = {key = "Device.Model", fallback = "Model"}
    return source
end)(), {"screen 'device', row 'model' title", "unknown field 'fallback'"})

refuses("a key missing from Localizable.strings names the screen, row and key", "device", (function ()
    local source = base()
    first_row(source).title = {key = "Device.Nope"}
    return source
end)(), {"screen 'device', row 'model' title", "key 'Device.Nope' is not in Localizable.strings"})

refuses("a text that is a bare string is refused", "device", (function ()
    local source = base()
    first_row(source).title = "Model"
    return source
end)(), {"row 'model' title", "a localized text must be a table"})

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
    source.sections[1].rows[1].on = "canLogIn"
    return source
end)(), {"row 'model'", "unknown field 'on'"})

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

local plain_screen = accepts("a plain table style is accepted", "device", (function ()
    local source = base()
    source.style = "plain"
    return source
end)())
if plain_screen then
    check(string.find(emit.implementation(plain_screen), "TGTableStyle TGDeviceScreenStyle(void) {\n\treturn TGTableStylePlain;\n}", 1, true) ~= nil,
        "a plain screen names the plain table style in its implementation")
    check(string.find(emit.header(plain_screen), "TGTableStyle TGDeviceScreenStyle(void);", 1, true) ~= nil,
        "every screen declares its table style")
end
local picked_style = accepts("a table style picked by the data source is accepted", "device", (function ()
    local source = base()
    source.style = {source = "tableStyle"}
    return source
end)())
if picked_style then
    check(string.find(emit.implementation(picked_style), "TGTableStyle TGDeviceScreenStyle(id<TGDeviceScreenSource> source) {\n\treturn [source tableStyle];\n}", 1, true) ~= nil,
        "a screen whose style comes from its data source asks the source for it in its implementation")
    check(string.find(emit.header(picked_style), "TGTableStyle TGDeviceScreenStyle(id<TGDeviceScreenSource> source);", 1, true) ~= nil,
        "a screen whose style comes from its data source declares the style function on the source")
    check(string.find(emit.header(picked_style), "- (TGTableStyle)tableStyle;", 1, true) ~= nil,
        "the data source protocol declares the table style getter")
end
refuses("an unknown table style is refused", "device", (function ()
    local source = base()
    source.style = "wide"
    return source
end)(), {"style must be \"grouped\" or \"plain\", or {source = getter}", "got 'wide'"})
refuses("a table style getter with another field is refused", "device", (function ()
    local source = base()
    source.style = {getter = "tableStyle"}
    return source
end)(), {"unknown field 'getter'"})
refuses("a table style getter that is not a getter name is refused", "device", (function ()
    local source = base()
    source.style = {source = "Table Style"}
    return source
end)(), {"source must name a getter of the data source returning the table style", "got 'Table Style'"})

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
        title = {key = "Device.Tier"}, value = "tierName"}}})
    return source
end)(), {"section 'hardware'", "used twice"})

check(string.find(emit.header(describe.screen("device", full(), ENGLISH, PRESETS)), "- (void)forget;", 1, true) ~= nil,
    "the destructive action is declared as a plain void selector")

local function with_row(row)
    local source = base()
    source.copied = nil
    source.sections[1].rows[1] = row
    return source
end

local function with_link(tone, action)
    return with_row({id = "open", kind = "link", title = {key = "Device.Tier"}, tone = tone, action = action})
end

local link = accepts("a link row takes an accent tone and an action", "device", with_link("accent", "openTier"))
if link then
    check(link.sections[1].rows[1].tone == "Accent", "the accent tone is recorded as the enum name")
    check(string.find(emit.implementation(link),
        '[TGTableRow linkRowWithIdentifier:@"open" title:TGStr_Device_Tier() tone:TGTableRowToneAccent action:^{ [weakSource openTier]; }]',
        1, true) ~= nil, "a link row is emitted as a link row with its tone and block")
    check(string.find(emit.header(link), "- (void)openTier;", 1, true) ~= nil, "a link action is declared as a plain void selector")
end

local info = accepts("a link row takes an info tone", "device", with_link("info", "openTier"))
if info then
    check(info.sections[1].rows[1].tone == "Info", "the info tone is recorded as the enum name")
end

refuses("a link row without a tone is refused", "device", with_link(nil, "openTier"), {"row 'open'", "needs a tone"})

local function with_footer(footer)
    local source = base()
    source.sections[1].footer = footer
    return source
end

local counted = accepts("a footer with a count argument is accepted", "device",
    with_footer({key = "Device.Minimum", args = {{format = "count", source = "minimumAge"}}}))
if counted then
    check(string.find(emit.header(counted), "- (NSInteger)minimumAge;", 1, true) ~= nil,
        "a count argument is declared as an integer getter")
    check(string.find(emit.implementation(counted),
        'footer:TGStr_Device_Minimum((long)[source minimumAge])',
        1, true) ~= nil, "a count argument is emitted as a long cast into the localized format")
end

local named = accepts("a footer with a text argument is accepted", "device",
    with_footer({key = "Device.Name", args = {{format = "text", source = "userName"}}}))
if named then
    check(string.find(emit.header(named), "- (NSString *)userName;", 1, true) ~= nil,
        "a text argument is declared as a text getter")
    check(string.find(emit.implementation(named), 'TGStr_Device_Name([source userName])',
        1, true) ~= nil, "a text argument is emitted as the object into the localized format")
end

refuses("a format without an argument is refused", "device", with_footer({key = "Device.Minimum"}),
    {"screen 'device', section 'hardware' footer", "has 1 format(s) and 0 argument(s)"})
refuses("an argument for a text without a format is refused", "device",
    with_footer({key = "Device.Model", args = {{format = "text", source = "userName"}}}), {"has 0 format(s) and 1 argument(s)"})
refuses("more arguments than formats are refused", "device",
    with_footer({key = "Device.Minimum", args = {{format = "count", source = "a"}, {format = "count", source = "b"}}}),
    {"has 1 format(s) and 2 argument(s)"})
refuses("a count argument on a text format is refused", "device",
    with_footer({key = "Device.Name", args = {{format = "count", source = "minimumAge"}}}),
    {"argument 1 of key 'Device.Name': is count and needs %ld, the text has %@"})
refuses("a text argument on a number format is refused", "device",
    with_footer({key = "Device.Minimum", args = {{format = "text", source = "userName"}}}),
    {"argument 1 of key 'Device.Minimum': is text and needs %@, the text has %ld"})
refuses("an unknown argument format is refused", "device",
    with_footer({key = "Device.Minimum", args = {{format = "elapsed", source = "when"}}}),
    {"format must be count, text, date or relative, got 'elapsed'"})
refuses("an argument with an unknown field is refused", "device",
    with_footer({key = "Device.Minimum", args = {{format = "count", source = "minimumAge", scale = 2}}}),
    {"unknown field 'scale'"})
refuses("a count argument that is a text getter elsewhere is refused", "device",
    with_footer({key = "Device.Minimum", args = {{format = "count", source = "modelName"}}}),
    {"selector 'modelName' is used as an integer getter and as a text getter"})
local positional = accepts("a positional specifier is counted as a format", "device",
    with_footer({key = "Device.Pair", args = {{format = "text", source = "userName"}, {format = "text", source = "modelName"}}}))
if positional then
    check(string.find(emit.implementation(positional), 'TGStr_Device_Pair([source userName], [source modelName])', 1, true) ~= nil,
        "positional arguments are emitted in order into the localized format")
end
refuses("a positional specifier with one argument is refused", "device",
    with_footer({key = "Device.Pair", args = {{format = "text", source = "userName"}}}),
    {"has 2 format(s) and 1 argument(s)"})

local function with_switch_request(request)
    return with_row({id = "notify", kind = "switch", title = {key = "Device.Tier"}, on = "isNotifying", action = request})
end

local switched = accepts("a switch with a request and policies is accepted", "device", with_switch_request({request = "setNotifying:",
    on_success = {}, on_failure = {"reload", "alert"}, alert = {key = "Device.Tier"}}))
if switched then
    check(string.find(emit.header(switched), "- (void)setNotifying:(BOOL)on completion:(void (^)(BOOL success))completion;", 1, true) ~= nil,
        "a switch request is declared as a setter with a completion")
    check(string.find(emit.implementation(switched),
        '^(BOOL on) { [weakSource setNotifying:on completion:^(BOOL success) { [weakScreen finishRequestWithSuccess:success successPolicy:TGTableRequestPolicyNone failurePolicy:(TGTableRequestPolicyReload | TGTableRequestPolicyAlert) errorText:TGStr_Device_Tier()]; }]; }',
        1, true) ~= nil, "a switch request sends the new state and reports the outcome with its policies")
    check(string.find(emit.implementation(switched), "__weak TGTableScreen *weakScreen = screen;", 1, true) ~= nil,
        "a screen with a request keeps a weak reference to itself for the completion")
end

local requested = accepts("a button with a request and a success policy is accepted", "device", with_row({id = "log", kind = "action",
    title = {key = "Device.Tier"}, action = {request = "logIn", on_success = {"reload"}, on_failure = {}}, enabled = "canLogIn"}))
if requested then
    check(string.find(emit.header(requested), "- (void)logInWithCompletion:(void (^)(BOOL success))completion;", 1, true) ~= nil,
        "a button request is declared with a completion")
    check(string.find(emit.implementation(requested),
        '^{ [weakSource logInWithCompletion:^(BOOL success) { [weakScreen finishRequestWithSuccess:success successPolicy:TGTableRequestPolicyReload failurePolicy:TGTableRequestPolicyNone errorText:nil]; }]; }',
        1, true) ~= nil, "a button request reloads on success and reports no error on failure")
end

refuses("a request without on_success is refused", "device", with_switch_request({request = "setNotifying:", on_failure = {}}),
    {"row 'notify' action: on_success must be a list of policies, {} for none"})
refuses("an alert without an alert text is refused", "device", with_switch_request({request = "setNotifying:", on_success = {},
    on_failure = {"alert"}}), {"an alert policy needs an alert text"})
refuses("an alert text without an alert policy is refused", "device", with_switch_request({request = "setNotifying:", on_success = {},
    on_failure = {"reload"}, alert = {key = "Device.Tier"}}), {"an alert text is given but no policy shows an alert"})
refuses("an unknown success policy is refused", "device", with_switch_request({request = "setNotifying:", on_success = {"copy"},
    on_failure = {}}), {"on_success takes alert or pop or reload, got 'copy'"})
local alerted = accepts("a success alert takes its text from the source", "device", with_row({id = "clear", kind = "destructive",
    title = {key = "Device.Tier"}, enabled = "canLogIn", action = {request = "clearCache", on_success = {"reload", "alert"},
    on_failure = {}, alert = {source = "clearResultText"}}}))
if alerted then
    check(string.find(emit.header(alerted), "- (NSString *)clearResultText;", 1, true) ~= nil, "an alert text from the source is a text getter")
    check(string.find(emit.implementation(alerted),
        '^{ [weakSource clearCacheWithCompletion:^(BOOL success) { [weakScreen finishRequestWithSuccess:success successPolicy:(TGTableRequestPolicyReload | TGTableRequestPolicyAlert) failurePolicy:TGTableRequestPolicyNone errorText:[source clearResultText]]; }]; }',
        1, true) ~= nil, "a success alert shows the source's text when the request succeeds")
end
refuses("a repeated policy is refused", "device", with_switch_request({request = "setNotifying:", on_success = {"reload", "reload"},
    on_failure = {}}), {"on_success repeats 'reload'"})
refuses("a switch request without a colon is refused", "device", with_switch_request({request = "setNotifying", on_success = {},
    on_failure = {}}), {"request must name a setter taking one BOOL"})
refuses("a button request with a colon is refused", "device", with_row({id = "log", kind = "action", title = {key = "Device.Tier"},
    action = {request = "logIn:", on_success = {}, on_failure = {}}}), {"request must name an action of the data source with no argument"})
refuses("an unknown request field is refused", "device", with_switch_request({request = "setNotifying:", on_success = {},
    on_failure = {}, retry = true}), {"unknown field 'retry'"})
local confirmed = accepts("a button request that confirms first is accepted", "device", with_row({id = "log", kind = "action",
    title = {key = "Device.Tier"}, action = {request = "logIn", on_success = {}, on_failure = {},
    confirm = {message = {key = "Device.Tier"}, button = {key = "Device.Model"}}}}))
if confirmed then
    check(string.find(emit.implementation(confirmed),
        "^{ [weakScreen confirmWithTitle:nil message:TGStr_Device_Tier() button:TGStr_Device_Model() perform:^{ [weakSource logInWithCompletion:^(BOOL success)",
        1, true) ~= nil, "a confirmation asks with its message and button and performs the request only when confirmed")
end
refuses("a confirmation on a switch is refused", "device", with_switch_request({request = "setNotifying:", on_success = {},
    on_failure = {}, confirm = {message = {key = "Device.Tier"}, button = {key = "Device.Model"}}}), {"a switch cannot confirm"})
refuses("a confirmation without a button is refused", "device", with_row({id = "log", kind = "action", title = {key = "Device.Tier"},
    action = {request = "logIn", on_success = {}, on_failure = {}, confirm = {message = {key = "Device.Tier"}}}}),
    {"needs a button, a localized text"})
local bare_confirm = accepts("a confirmation may omit its message", "device", with_row({id = "log", kind = "action", title = {key = "Device.Tier"},
    action = {request = "logIn", on_success = {}, on_failure = {}, confirm = {button = {key = "Device.Model"}}}}))
if bare_confirm then
    check(string.find(emit.implementation(bare_confirm), "confirmWithTitle:nil message:nil button:TGStr_Device_Model() perform:",
        1, true) ~= nil, "a confirmation without a message asks with its button alone")
end
refuses("an unknown confirmation field is refused", "device", with_row({id = "log", kind = "action", title = {key = "Device.Tier"},
    action = {request = "logIn", on_success = {}, on_failure = {}, confirm = {message = {key = "Device.Tier"},
    button = {key = "Device.Model"}, destructive = true}}}), {"unknown field 'destructive'"})
local prompted = accepts("a button request that prompts for text is accepted", "device", with_row({id = "name", kind = "action",
    title = {key = "Device.Tier"}, action = {request = "setNotifying:", on_success = {}, on_failure = {},
    prompt = {message = {key = "Device.Tier"}, button = {key = "Device.Model"}, placeholder = {key = "Device.Copied"}}}}))
if prompted then
    check(string.find(emit.header(prompted), "- (void)setNotifying:(NSString *)value completion:(void (^)(BOOL success))completion;", 1, true) ~= nil,
        "a text request is declared as a text setter with a completion")
    check(string.find(emit.implementation(prompted),
        "promptWithTitle:nil message:TGStr_Device_Tier() placeholder:TGStr_Device_Copied() keyboard:TGTableKeyboardText initial:nil button:TGStr_Device_Model() perform:^(NSString *value) { [weakSource setNotifying:value completion:^(BOOL success)",
        1, true) ~= nil, "a prompt asks for text and sends the entered value to the setter only when the button is pressed")
end
refuses("a prompt on a switch is refused", "device", with_switch_request({request = "setNotifying:", on_success = {},
    on_failure = {}, prompt = {message = {key = "Device.Tier"}, button = {key = "Device.Model"}}}), {"a switch cannot prompt"})
refuses("a prompt without a button is refused", "device", with_row({id = "name", kind = "action", title = {key = "Device.Tier"},
    action = {request = "setNotifying:", on_success = {}, on_failure = {}, prompt = {message = {key = "Device.Tier"}}}}),
    {"needs a message and a button"})
refuses("a prompt that is also a confirmation is refused", "device", with_row({id = "name", kind = "action", title = {key = "Device.Tier"},
    action = {request = "setNotifying:", on_success = {}, on_failure = {}, confirm = {message = {key = "Device.Tier"}, button = {key = "Device.Model"}},
    prompt = {message = {key = "Device.Tier"}, button = {key = "Device.Model"}}}}), {"confirms or prompts, not both"})
refuses("a prompt request that is not a setter is refused", "device", with_row({id = "name", kind = "action", title = {key = "Device.Tier"},
    action = {request = "logIn", on_success = {}, on_failure = {}, prompt = {message = {key = "Device.Tier"}, button = {key = "Device.Model"}}}}),
    {"request must name a setter taking one text"})
local sized = accepts("a value row formatted as bytes is accepted", "device", with_row({id = "size", kind = "value",
    title = {key = "Device.Model"}, value = {source = "size", format = "bytes"}}))
if sized then
    check(string.find(emit.header(sized), "- (long long)size;", 1, true) ~= nil, "a bytes value is declared as a long long getter")
    check(string.find(emit.implementation(sized), "detail:TGMediaFormatBytes([source size])", 1, true) ~= nil,
        "a bytes value is formatted by the byte formatter")
end
local toggled = accepts("a value row showing on or off is accepted", "device", with_row({id = "state", kind = "value",
    title = {key = "Device.Model"}, value = {source = "enabled", format = "on_off"}}))
if toggled then
    check(string.find(emit.header(toggled), "- (BOOL)enabled;", 1, true) ~= nil, "an on or off value is declared as a BOOL getter")
    check(string.find(emit.implementation(toggled), "detail:([source enabled] ? TGStr_Common_On() : TGStr_Common_Off())", 1, true) ~= nil,
        "an on or off value shows the localized on or off text")
end
refuses("a value format other than bytes, on_off, date or relative is refused", "device", with_row({id = "state", kind = "value",
    title = {key = "Device.Model"}, value = {source = "enabled", format = "elapsed"}}), {"format must be bytes, on_off, date or relative, got 'elapsed'"})
local dated = accepts("a value row formatted as a date is accepted", "device", with_row({id = "since", kind = "value",
    title = {key = "Device.Model"}, value = {source = "joined", format = "date", missing = {key = "Device.Copied"}}}))
if dated then
    check(string.find(emit.header(dated), "- (long long)joined;", 1, true) ~= nil, "a date value is declared as a timestamp getter")
    check(string.find(emit.implementation(dated), "detail:TGTableFormatDate([source joined], TGStr_Device_Copied())", 1, true) ~= nil,
        "a date value is formatted by the date formatter with its missing text")
end
refuses("a date value without a missing text is refused", "device", with_row({id = "since", kind = "value",
    title = {key = "Device.Model"}, value = {source = "joined", format = "date"}}),
    {"a date needs the text to show when the date is missing"})
refuses("a missing text on a value that is not a date is refused", "device", with_row({id = "size", kind = "value",
    title = {key = "Device.Model"}, value = {source = "size", format = "bytes", missing = {key = "Device.Copied"}}}),
    {"only a date or a relative time takes a missing text"})
local relative_value = accepts("a value row formatted as a relative time is accepted", "device", with_row({id = "since", kind = "value",
    title = {key = "Device.Model"}, value = {source = "joined", format = "relative", missing = {key = "Device.Copied"}}}))
if relative_value then
    check(string.find(emit.implementation(relative_value), "detail:TGTableFormatRelative([source joined], TGStr_Device_Copied())", 1, true) ~= nil,
        "a relative value is formatted by the relative formatter with its missing text")
end
refuses("a relative value without a missing text is refused", "device", with_row({id = "since", kind = "value",
    title = {key = "Device.Model"}, value = {source = "joined", format = "relative"}}),
    {"a relative time needs the text to show when the time is missing"})
local relative_footer = accepts("a relative argument in a footer is accepted", "device", with_footer({key = "Device.Name",
    args = {{format = "relative", source = "joined", missing = {key = "Device.Copied"}}}}))
if relative_footer then
    check(string.find(emit.header(relative_footer), "- (long long)joined;", 1, true) ~= nil, "a relative argument is declared as a timestamp getter")
    check(string.find(emit.implementation(relative_footer),
        "TGStr_Device_Name(TGTableFormatRelative([source joined], TGStr_Device_Copied()))", 1, true) ~= nil,
        "a relative argument is formatted by the relative formatter with its missing text")
end
refuses("a relative argument without a missing text is refused", "device",
    with_footer({key = "Device.Name", args = {{format = "relative", source = "joined"}}}),
    {"a relative time needs the text to show when the time is missing"})
local dated_footer = accepts("a date argument in a footer is accepted", "device", with_footer({key = "Device.Name",
    args = {{format = "date", source = "deletionDate", missing = {key = "Device.Copied"}}}}))
if dated_footer then
    check(string.find(emit.header(dated_footer), "- (long long)deletionDate;", 1, true) ~= nil, "a date argument is declared as a timestamp getter")
    check(string.find(emit.implementation(dated_footer),
        "TGStr_Device_Name(TGTableFormatDate([source deletionDate], TGStr_Device_Copied()))", 1, true) ~= nil,
        "a date argument is formatted by the date formatter with its missing text")
end
refuses("a date argument without a missing text is refused", "device",
    with_footer({key = "Device.Name", args = {{format = "date", source = "deletionDate"}}}),
    {"a date needs the text to show when the date is missing"})
refuses("a missing text on a count argument is refused", "device",
    with_footer({key = "Device.Minimum", args = {{format = "count", source = "minimumAge", missing = {key = "Device.Copied"}}}}),
    {"only a date or a relative time takes a missing text"})
local prompt_formats = accepts("a prompt with a number pad, an initial text and a dynamic message is accepted", "device", with_row({id = "price",
    kind = "disclosure", title = {key = "Device.Tier"}, value = "priceText", action = {request = "setPrice:", on_success = {}, on_failure = {},
    prompt = {message = {source = "priceFooter"}, button = {key = "Device.Model"}, keyboard = "number", initial = "priceText"}}}))
if prompt_formats then
    check(string.find(emit.header(prompt_formats), "- (void)setPrice:(NSString *)value completion:(void (^)(BOOL success))completion;", 1, true) ~= nil,
        "a number prompt is declared as a text setter with a completion")
    check(string.find(emit.implementation(prompt_formats),
        "promptWithTitle:nil message:[source priceFooter] placeholder:nil keyboard:TGTableKeyboardNumber initial:[source priceText] button:TGStr_Device_Model() perform:^(NSString *value) { [weakSource setPrice:value completion:^(BOOL success)",
        1, true) ~= nil, "a number prompt shows the dynamic message, the initial text and the number pad")
end
refuses("a prompt keyboard other than text or number is refused", "device", with_row({id = "price", kind = "action",
    title = {key = "Device.Tier"}, action = {request = "setPrice:", on_success = {}, on_failure = {},
    prompt = {message = {key = "Device.Tier"}, button = {key = "Device.Model"}, keyboard = "email"}}}),
    {"keyboard must be text or number, got 'email'"})
local function with_choice(choice)
    return with_row({id = "auto_delete", kind = "choice", title = {key = "Device.Tier"}, choice = choice})
end
local function two_options()
    return {{title = {key = "Device.Model"}, value = 0}, {title = {key = "Device.Tier"}, value = 86400}}
end
local picked = accepts("a choice row picks one of fixed integer options", "device", with_choice({current = "tierCount",
    choose = "setTierCount:", options = two_options()}))
if picked then
    check(picked.sections[1].rows[1].kind == "choice", "a choice row keeps its kind")
    check(string.find(emit.header(picked), "- (NSInteger)tierCount;", 1, true) ~= nil, "a choice's current value is declared as an integer getter")
    check(string.find(emit.header(picked), "- (void)setTierCount:(NSInteger)value;", 1, true) ~= nil, "a choice's setter takes one integer")
    check(string.find(emit.implementation(picked),
        '[TGTableRow choiceRowWithIdentifier:@"auto_delete" title:TGStr_Device_Tier() current:[source tierCount] options:@[[TGTableOption optionWithTitle:TGStr_Device_Model() value:0], [TGTableOption optionWithTitle:TGStr_Device_Tier() value:86400]] choose:^(NSInteger value) { [weakSource setTierCount:value]; }]',
        1, true) ~= nil, "a choice row is emitted with its options, current value and setter")
end
refuses("a choice needs current, options and choose", "device", with_choice({current = "tierCount", choose = "setTierCount:"}),
    {"row 'auto_delete'", "needs current, options and choose"})
refuses("a choice options is a list", "device", with_choice({current = "tierCount", choose = "setTierCount:", options = {}}),
    {"options must be a list"})
refuses("a choice option takes only title and value", "device", with_choice({current = "tierCount", choose = "setTierCount:",
    options = {{title = {key = "Device.Model"}, value = 0, enabled = true}}}), {"unknown field 'enabled'"})
refuses("a choice value is a whole number", "device", with_choice({current = "tierCount", choose = "setTierCount:",
    options = {{title = {key = "Device.Model"}, value = 1.5}}}), {"value must be a whole number, got '1.5'"})
refuses("a choice value is used once", "device", with_choice({current = "tierCount", choose = "setTierCount:",
    options = {{title = {key = "Device.Model"}, value = 0}, {title = {key = "Device.Tier"}, value = 0}}}), {"value 0 is used twice"})
refuses("a choice has no action", "device", with_row({id = "auto_delete", kind = "choice", title = {key = "Device.Tier"},
    action = "openTier", choice = {current = "tierCount", choose = "setTierCount:", options = two_options()}}), {"unknown field 'action'"})
refuses("a choice current value is an integer getter", "device", with_choice({current = "", choose = "setTierCount:",
    options = two_options()}), {"current must name an integer getter"})
refuses("a choice setter names a setter", "device", with_choice({current = "tierCount", choose = "setTierCount",
    options = two_options()}), {"choose must name an integer setter"})
local static_subtitle = accepts("a subtitle row shows a fixed subtitle", "device", with_row({id = "tier", kind = "subtitle",
    title = {key = "Device.Tier"}, subtitle = {key = "Device.Model"}}))
if static_subtitle then
    check(static_subtitle.sections[1].rows[1].kind == "subtitle", "a subtitle row keeps its kind")
    check(string.find(emit.implementation(static_subtitle),
        '[TGTableRow subtitleRowWithIdentifier:@"tier" title:TGStr_Device_Tier() subtitle:TGStr_Device_Model() action:nil]',
        1, true) ~= nil, "a static subtitle row is emitted without an action")
end
local live_subtitle = accepts("a subtitle row reads a getter and runs an action", "device", with_row({id = "tier", kind = "subtitle",
    title = {key = "Device.Tier"}, subtitle = {source = "joined"}, action = "openTier"}))
if live_subtitle then
    check(string.find(emit.implementation(live_subtitle),
        '[TGTableRow subtitleRowWithIdentifier:@"tier" title:TGStr_Device_Tier() subtitle:[source joined] action:^{ [weakSource openTier]; }]',
        1, true) ~= nil, "a subtitle row reads its subtitle from a getter and runs its action when tapped")
end
refuses("a subtitle row needs a subtitle", "device", with_row({id = "tier", kind = "subtitle", title = {key = "Device.Tier"}}),
    {"a subtitle row needs a subtitle"})
refuses("a subtitle row takes no value", "device", with_row({id = "tier", kind = "subtitle", title = {key = "Device.Tier"},
    subtitle = {key = "Device.Model"}, value = "joined"}), {"unknown field 'value'"})
refuses("a subtitle row takes no choice", "device", with_row({id = "tier", kind = "subtitle", title = {key = "Device.Tier"},
    subtitle = {key = "Device.Model"}, choice = {}}), {"unknown field 'choice'"})
local plain_avatar = accepts("an avatar row shows a user's photo from a getter", "device", with_row({id = "bot", kind = "avatar",
    title = {key = "Device.Tier"}, avatar = {source = "userId"}}))
if plain_avatar then
    check(plain_avatar.sections[1].rows[1].kind == "avatar", "an avatar row keeps its kind")
    check(string.find(emit.header(plain_avatar), "- (int64_t)userId;", 1, true) ~= nil,
        "an avatar's user id is declared as an integer getter")
    check(string.find(emit.implementation(plain_avatar),
        '[TGTableRow avatarRowWithIdentifier:@"bot" title:TGStr_Device_Tier() subtitle:nil userId:[source userId] action:nil]',
        1, true) ~= nil, "an avatar row without a subtitle or action is emitted with its user id")
end
local live_avatar = accepts("an avatar row takes a subtitle and runs an action", "device", with_row({id = "bot", kind = "avatar",
    title = {key = "Device.Tier"}, subtitle = {source = "joined"}, avatar = {source = "userId"}, action = "openTier"}))
if live_avatar then
    check(string.find(emit.implementation(live_avatar),
        '[TGTableRow avatarRowWithIdentifier:@"bot" title:TGStr_Device_Tier() subtitle:[source joined] userId:[source userId] action:^{ [weakSource openTier]; }]',
        1, true) ~= nil, "an avatar row with a subtitle and an action is emitted with both")
end
refuses("an avatar row needs an avatar", "device", with_row({id = "bot", kind = "avatar", title = {key = "Device.Tier"}}),
    {"an avatar row needs avatar = {source"})
refuses("an avatar is a source table", "device", with_row({id = "bot", kind = "avatar", title = {key = "Device.Tier"},
    avatar = "userId"}), {"an avatar row needs avatar = {source"})
refuses("an avatar source takes only source", "device", with_row({id = "bot", kind = "avatar", title = {key = "Device.Tier"},
    avatar = {source = "userId", key = "Device.Model"}}), {"unknown field 'key'"})
refuses("an avatar row takes no value", "device", with_row({id = "bot", kind = "avatar", title = {key = "Device.Tier"},
    avatar = {source = "userId"}, value = "joined"}), {"unknown field 'value'"})
local shown_image = accepts("an image row shows an image from a getter", "device", with_row({id = "logo", kind = "image",
    title = {key = "Device.Tier"}, image = {source = "logoImage"}}))
if shown_image then
    check(string.find(emit.header(shown_image), "- (UIImage *)logoImage;", 1, true) ~= nil,
        "an image is declared as an image getter")
    check(string.find(emit.implementation(shown_image),
        '[TGTableRow imageRowWithIdentifier:@"logo" title:TGStr_Device_Tier() subtitle:nil image:[source logoImage] action:nil]',
        1, true) ~= nil, "an image row without a subtitle or action is emitted with its image getter")
end
local tapped_image = accepts("an image row runs an action when tapped", "device", with_row({id = "logo", kind = "image",
    title = {key = "Device.Tier"}, subtitle = {key = "Device.Model"}, image = {source = "logoImage"}, action = "openTier"}))
if tapped_image then
    check(string.find(emit.implementation(tapped_image),
        '[TGTableRow imageRowWithIdentifier:@"logo" title:TGStr_Device_Tier() subtitle:TGStr_Device_Model() image:[source logoImage] action:^{ [weakSource openTier]; }]',
        1, true) ~= nil, "an image row with a subtitle and an action is emitted with both")
end
refuses("an image row needs an image", "device", with_row({id = "logo", kind = "image", title = {key = "Device.Tier"}}),
    {"an image row needs image = {source"})
refuses("an image is a source table", "device", with_row({id = "logo", kind = "image", title = {key = "Device.Tier"},
    image = "logoImage"}), {"an image row needs image = {source"})
refuses("an image row takes no avatar", "device", with_row({id = "logo", kind = "image", title = {key = "Device.Tier"},
    image = {source = "logoImage"}, avatar = {source = "userId"}}), {"unknown field 'avatar'"})
local styled_subtitle = accepts("a subtitle row sets its text styles, detail lines and disclosure", "device", with_row({id = "tier", kind = "subtitle",
    title = {key = "Device.Tier"}, subtitle = {key = "Device.Model"}, title_style = "bold17", detail_style = "system",
    detail_lines = 2, disclosure = true}))
if styled_subtitle then
    check(string.find(emit.implementation(styled_subtitle),
        '[[TGTableRow subtitleRowWithIdentifier:@"tier" title:TGStr_Device_Tier() subtitle:TGStr_Device_Model() action:nil] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleSystem detailLines:2 disclosed:YES]',
        1, true) ~= nil, "a styled subtitle row is emitted with its title style, detail style, detail lines and disclosure")
end
local styled_avatar = accepts("an avatar row takes text styles", "device", with_row({id = "bot", kind = "avatar",
    title = {key = "Device.Tier"}, subtitle = {source = "joined"}, avatar = {source = "userId"}, title_style = "regular15",
    detail_style = "regular12"}))
if styled_avatar then
    check(string.find(emit.implementation(styled_avatar),
        "styledWithTitleStyle:TGTableTextStyleRegular15 detailStyle:TGTableTextStyleRegular12 detailLines:1 disclosed:NO]",
        1, true) ~= nil, "a styled avatar row is emitted with its styles and the default single detail line")
end
refuses("a title style is one of the named tokens", "device", with_row({id = "tier", kind = "subtitle", title = {key = "Device.Tier"},
    subtitle = {key = "Device.Model"}, title_style = "huge"}), {"title_style must be default, system, bold17, regular15, regular12 or regular16, got 'huge'"})
accepts("a disclosure row takes the 16 point detail style", "device", with_row({id = "model", kind = "disclosure",
    title = {key = "Device.Model"}, value = "modelName", action = "openTier", title_style = "bold17", detail_style = "regular16"}))
refuses("detail lines are a whole number from one to three", "device", with_row({id = "tier", kind = "subtitle", title = {key = "Device.Tier"},
    subtitle = {key = "Device.Model"}, detail_lines = 4}), {"detail_lines must be a whole number from 1 to 3, got '4'"})
refuses("disclosure is true or false", "device", with_row({id = "tier", kind = "subtitle", title = {key = "Device.Tier"},
    subtitle = {key = "Device.Model"}, disclosure = "yes"}), {"disclosure must be true or false"})
refuses("an action row takes no disclosure", "device", with_row({id = "tier", kind = "action", title = {key = "Device.Tier"},
    action = "openTier", disclosure = true}), {"unknown field 'disclosure'"})
local function with_navigation(action)
    return with_row({id = "open", kind = "disclosure", title = {key = "Device.Tier"}, action = action})
end
local pushed = accepts("a disclosure row pushes a screen from a getter", "device", with_navigation({screen = "rulesController"}))
if pushed then
    check(string.find(emit.header(pushed), "- (UIViewController *)rulesController;", 1, true) ~= nil, "a pushed screen is declared as a view controller getter")
    check(string.find(emit.implementation(pushed), 'action:^{ [weakScreen pushController:[weakSource rulesController]]; }]', 1, true) ~= nil,
        "a pushed screen is pushed on the table controller when tapped")
end
local linked = accepts("a disclosure row opens a URL from a getter", "device", with_navigation({url = "tierURL"}))
if linked then
    check(string.find(emit.header(linked), "- (NSString *)tierURL;", 1, true) ~= nil, "a URL is declared as a text getter")
    check(string.find(emit.implementation(linked), 'action:^{ [weakScreen openURL:[weakSource tierURL]]; }]', 1, true) ~= nil,
        "a URL is opened on the table controller when tapped")
end
refuses("a navigation names one target", "device", with_navigation({url = "tierURL", screen = "rulesController"}),
    {"a navigation names one of url or screen"})
refuses("a navigation takes no request fields", "device", with_navigation({url = "tierURL", request = "logIn"}),
    {"unknown field 'request'"})
refuses("a switch cannot open or push", "device", with_row({id = "state", kind = "switch", title = {key = "Device.Tier"},
    on = "enabled", action = {screen = "rulesController"}}), {"a switch cannot open a URL or push a screen"})
local function with_untitled_footer(value)
    local source = base()
    source.sections[1].untitled_footer = value
    return source
end
local footed = accepts("a section without footer text states its untitled footer height", "device", with_untitled_footer(8))
if footed then
    check(string.find(emit.implementation(footed), "[hardwareSection overrideUntitledFooterHeight:8];", 1, true) ~= nil,
        "an untitled footer height is set on the section it belongs to")
end
accepts("a section can take the UIKit untitled footer height", "device", with_untitled_footer("uikit"))
refuses("a section with footer text takes no untitled footer height", "device", (function ()
    local source = with_untitled_footer(8)
    source.sections[1].footer = {key = "Device.Model"}
    return source
end)(), {"takes no untitled footer height"})
refuses("an untitled footer height is points or uikit", "device", with_untitled_footer(-3),
    {"untitled_footer must be a height in points or uikit, got '-3'"})
local headless = with_untitled_footer(nil)
headless.sections[1].header = nil
headless.sections[1].untitled_header = 14
local headed = accepts("a section without header text states its untitled header height", "device", headless)
if headed then
    check(string.find(emit.implementation(headed), "[hardwareSection overrideUntitledHeaderHeight:14];", 1, true) ~= nil,
        "an untitled header height is set on the section it belongs to")
end
refuses("a section with header text takes no untitled header height", "device", (function ()
    local source = with_untitled_footer(nil)
    source.sections[1].untitled_header = 14
    return source
end)(), {"takes no untitled header height"})
local sourced_header = with_untitled_footer(nil)
sourced_header.sections[1].header = {source = "sectionTitle"}
sourced_header.sections[1].untitled_header = 14
local sourced = accepts("a header source that can be empty takes an untitled header height", "device", sourced_header)
if sourced then
    check(string.find(emit.implementation(sourced), "[hardwareSection overrideUntitledHeaderHeight:14];", 1, true) ~= nil,
        "an untitled header height beside a header source is set on the section it belongs to")
end
local sourced_footer = with_untitled_footer(1)
sourced_footer.sections[1].footer = {source = "sectionFooter"}
accepts("a footer source that can be empty takes an untitled footer height", "device", sourced_footer)
refuses("a link row styled destructive is refused", "device", with_link("destructive", "openTier"),
    {"row 'open'", "a destructive action is the red plate, not a text link"})
refuses("a link row with an unknown tone is refused", "device", with_link("red", "openTier"),
    {"row 'open'", "tone must be accent or info, got 'red'"})
refuses("a link row without an action is refused", "device", with_link("accent", nil), {"row 'open'", "has no action selector"})
refuses("a link action may not take an argument", "device", with_link("accent", "openTier:"), {"row 'open'", "no argument"})
refuses("a destructive row styled as a normal one is refused", "device", with_row({id = "delete", kind = "destructive",
    title = {key = "Device.Forget"}, action = "forget", tone = "accent"}),
    {"row 'delete'", "cannot take a tone", "cannot be styled as a normal row"})
refuses("a plate action row styled destructive is refused", "device", with_row({id = "go", kind = "action",
    title = {key = "Device.Tier"}, action = "go", tone = "destructive"}),
    {"row 'go'", "only a link row takes a tone"})
refuses("a switch row without a change selector is refused", "device", with_row({id = "notify", kind = "switch",
    title = {key = "Device.Tier"}, on = "isNotifying"}), {"row 'notify'", "has no action selector"})
local locked_switch = accepts("a switch row reads its disabled state from a getter", "device", with_row({id = "notify", kind = "switch",
    title = {key = "Device.Tier"}, on = "isNotifying", action = "setNotifying:", disabled = "isLocked"}))
if locked_switch then
    check(string.find(emit.implementation(locked_switch), "disabledWhen:[source isLocked]]", 1, true) ~= nil,
        "the disabled getter is read when the screen is built")
    check(string.find(emit.header(locked_switch), "- (BOOL)isLocked;", 1, true) ~= nil,
        "the disabled getter is declared on the data source as BOOL")
end
refuses("a disabled flag is refused on an action row", "device", with_row({id = "go", kind = "action",
    title = {key = "Device.Tier"}, action = "go", disabled = "isLocked"}), {"row 'go'", "unknown field 'disabled'"})

local text_row = accepts("a text row reads a getter and reports each edit to a setter", "device", with_row({id = "model", kind = "text",
    title = {key = "Device.Model"}, value = "modelName", changed = "setModelName:", placeholder = {key = "Device.Model"}}))
if text_row then
    check(string.find(emit.implementation(text_row),
        '[TGTableRow textRowWithIdentifier:@"model" title:TGStr_Device_Model() text:[source modelName] placeholder:TGStr_Device_Model() numeric:NO secure:NO changed:^(NSString *text) { [weakSource setModelName:text]; }]',
        1, true) ~= nil, "a text row is emitted with its getter, placeholder, keyboard, secure flag and change block")
    check(string.find(emit.header(text_row), "- (void)setModelName:(NSString *)text;", 1, true) ~= nil,
        "a text row's change setter is declared on the data source taking the text")
end
local secret_text = accepts("a secure number text row takes a number pad", "device", with_row({id = "pin", kind = "text",
    title = {key = "Device.Model"}, value = "modelName", changed = "setModelName:", keyboard = "number", secure = true}))
if secret_text then
    check(string.find(emit.implementation(secret_text), "numeric:YES secure:YES", 1, true) ~= nil,
        "a number keyboard and a secure flag are emitted on the text row")
end
refuses("a text row without a getter is refused", "device", with_row({id = "model", kind = "text",
    title = {key = "Device.Model"}, changed = "setModelName:"}), {"row 'model'", "needs a value selector"})
refuses("a text row without a change selector is refused", "device", with_row({id = "model", kind = "text",
    title = {key = "Device.Model"}, value = "modelName"}), {"row 'model'", "needs a changed selector"})
refuses("a text row's change selector ends in a colon", "device", with_row({id = "model", kind = "text",
    title = {key = "Device.Model"}, value = "modelName", changed = "setModelName"}),
    {"row 'model'", "changed must name a setter taking one text, ending in a colon like setSomething:, got 'setModelName'"})
refuses("a text row keyboard is text, number or email", "device", with_row({id = "model", kind = "text",
    title = {key = "Device.Model"}, value = "modelName", changed = "setModelName:", keyboard = "phone"}),
    {"row 'model'", "keyboard must be text, number or email, got 'phone'"})
refuses("a text row secure flag is true, false or a getter", "device", with_row({id = "model", kind = "text",
    title = {key = "Device.Model"}, value = "modelName", changed = "setModelName:", secure = "Yes"}),
    {"row 'model'", "secure must name a BOOL getter of the data source"})
refuses("a text row takes no action", "device", with_row({id = "model", kind = "text", title = {key = "Device.Model"},
    value = "modelName", changed = "setModelName:", action = "forget"}), {"row 'model'", "unknown field 'action'"})
do
    local flags = accepts("a text row reads its secure, numeric, email and disabled flags from getters", "device",
        with_row({id = "code", kind = "text", title = {key = "Device.Model"}, value = "modelName", changed = "setModelName:",
            secure = "hidesText", numeric = "wantsDigits", disabled = "isBusy"}))
    if flags then
        check(string.find(emit.implementation(flags), "numeric:[source wantsDigits] secure:[source hidesText]", 1, true) ~= nil,
            "the numeric and secure getters are read when the screen is built")
        check(string.find(emit.implementation(flags), "disabledWhen:[source isBusy]", 1, true) ~= nil,
            "the disabled getter is read when the screen is built")
        check(string.find(emit.header(flags), "- (BOOL)wantsDigits;", 1, true) ~= nil
            and string.find(emit.header(flags), "- (BOOL)isBusy;", 1, true) ~= nil,
            "the flag getters are declared on the data source as BOOL")
    end
    local mail = accepts("a text row takes its email keyboard from a getter", "device", with_row({id = "mail", kind = "text",
        title = {key = "Device.Model"}, value = "modelName", changed = "setModelName:", email = "usesEmail"}))
    if mail then
        check(string.find(emit.implementation(mail), "emailKeyboardWhen:[source usesEmail]", 1, true) ~= nil,
            "the email getter is read when the screen is built")
    end
    local both = accepts("a text row may read both keyboard getters, and the number keyboard wins", "device", with_row({id = "code",
        kind = "text", title = {key = "Device.Model"}, value = "modelName", changed = "setModelName:", numeric = "wantsDigits", email = "wantsMail"}))
    if both then
        check(string.find(emit.implementation(both), "numeric:[source wantsDigits]", 1, true) ~= nil
            and string.find(emit.implementation(both), "emailKeyboardWhen:[source wantsMail]", 1, true) ~= nil,
            "both keyboard getters are read when the screen is built")
    end
    refuses("a fixed keyboard and a keyboard getter are not both given", "device", with_row({id = "mail", kind = "text",
        title = {key = "Device.Model"}, value = "modelName", changed = "setModelName:", keyboard = "number", numeric = "wantsDigits"}),
        {"row 'mail'", "keyboard is a fixed keyboard"})
    local prefixed = accepts("a text row with a prefix fills its row", "device", with_row({id = "public", kind = "text",
        title = {key = "Device.Model"}, value = "modelName", changed = "setModelName:", prefix = "t.me/", fill = true}))
    if prefixed then
        check(string.find(emit.implementation(prefixed), 'prefixedWith:@"t.me/"', 1, true) ~= nil,
            "a prefix is emitted as the text before the field")
    end
    refuses("a prefix needs a full-width row", "device", with_row({id = "public", kind = "text",
        title = {key = "Device.Model"}, value = "modelName", changed = "setModelName:", prefix = "t.me/"}),
        {"row 'public'", "a prefix sits in a full-width row, so it needs fill = true"})
    refuses("a prefix may not hold a quote", "device", with_row({id = "public", kind = "text",
        title = {key = "Device.Model"}, value = "modelName", changed = "setModelName:", prefix = 'a"b', fill = true}),
        {"row 'public'", "prefix must be a short plain string"})
    local username = accepts("a text row sanitizes its text to a username", "device", with_row({id = "handle", kind = "text",
        title = {key = "Device.Model"}, value = "modelName", changed = "setModelName:", sanitize = "username"}))
    if username then
        check(string.find(emit.implementation(username), "sanitizedWith:TGTableTextSanitizerUsername", 1, true) ~= nil,
            "the username sanitizer is emitted from the closed list")
    end
    refuses("a sanitizer is taken from the closed list", "device", with_row({id = "handle", kind = "text",
        title = {key = "Device.Model"}, value = "modelName", changed = "setModelName:", sanitize = "phone"}),
        {"row 'handle'", "sanitize must be username, got 'phone'"})
    local debounced = accepts("a text row debounces a request action", "device", with_row({id = "handle", kind = "text",
        title = {key = "Device.Model"}, value = "modelName", changed = "setModelName:", debounce = {action = "checkName", delay = 0.4}}))
    if debounced then
        check(string.find(emit.implementation(debounced), "debouncedWithDelay:0.4 action:^{ [weakSource checkName]; }", 1, true) ~= nil,
            "the debounced action is emitted with its delay in seconds")
        check(string.find(emit.implementation(debounced), "[weakSource checkName]", 1, true) ~= nil
            and string.find(emit.implementation(debounced), "__weak id<", 1, true) ~= nil,
            "a debounced action takes the weak source")
    end
    refuses("a debounce delay above the limit is refused", "device", with_row({id = "handle", kind = "text",
        title = {key = "Device.Model"}, value = "modelName", changed = "setModelName:", debounce = {action = "checkName", delay = 9}}),
        {"row 'handle' debounce: delay must be a number of seconds above zero and at most 5"})
    refuses("a debounce takes only an action and a delay", "device", with_row({id = "handle", kind = "text",
        title = {key = "Device.Model"}, value = "modelName", changed = "setModelName:", debounce = {action = "checkName", delay = 1, wait = 2}}),
        {"unknown field 'wait'"})
    refuses("a debounced action takes no argument", "device", with_row({id = "handle", kind = "text",
        title = {key = "Device.Model"}, value = "modelName", changed = "setModelName:", debounce = {action = "checkName:", delay = 1}}),
        {"debounce: action must name an action of the data source with no argument"})
    refuses("a debounce is only for text rows", "device", with_row({id = "run", kind = "action", title = {key = "Device.Model"},
        action = "run", debounce = {action = "checkName", delay = 1}}), {"row 'run'", "unknown field 'debounce'"})
    local hint = accepts("a text row with no correction is emitted without autocorrection", "device", with_row({id = "hint",
        kind = "text", title = {key = "Device.Model"}, value = "modelName", changed = "setModelName:", exact = true}))
    if hint then
        check(string.find(emit.implementation(hint), "withoutCorrection]", 1, true) ~= nil,
            "a text row with exact set is emitted without autocorrection")
    end
    refuses("a text row's exact flag is true", "device", with_row({id = "hint", kind = "text",
        title = {key = "Device.Model"}, value = "modelName", changed = "setModelName:", exact = "yes"}),
        {"row 'hint'", "exact must be true when it is given"})
    local map = accepts("a location map component row takes its coordinates from getters", "device", with_row({id = "map",
        kind = "component", slot = "location_map", height = 160, latitude = "pinLatitude", longitude = "pinLongitude",
        action = "openPin"}))
    if map then
        check(string.find(emit.implementation(map), "[TGTableRow componentRowWithIdentifier:@\"map\" height:160 data:[TGTableLocationMapData dataWithLatitude:[source pinLatitude] longitude:[source pinLongitude]]] tappedWith:^{ [weakSource openPin]; }", 1, true) ~= nil,
            "a component row is emitted with its slot data object, height and tap action")
        check(string.find(emit.implementation(map), '#import "TGTableLocationMapData.h"', 1, true) ~= nil,
            "a screen with a location map imports its slot data class")
        check(string.find(emit.header(map), "- (double)pinLatitude;", 1, true) ~= nil
            and string.find(emit.header(map), "- (double)pinLongitude;", 1, true) ~= nil,
            "the coordinate getters are declared on the data source as doubles")
    end
    refuses("a component tap is an action with no argument", "device", with_row({id = "map", kind = "component",
        slot = "location_map", height = 160, latitude = "a", longitude = "b", action = "openPin:"}),
        {"row 'map'", "action must name an action of the data source with no argument"})
    refuses("a component is one of the registered components", "device", with_row({id = "map", kind = "component",
        slot = "calendar", height = 160, latitude = "a", longitude = "b"}),
        {"row 'map'", "slot must be one of call_summary, chart, disk_usage, location_map, profile, story_preview, got 'calendar'"})
    local chart = accepts("a chart component row takes its points and dates from getters", "device", with_row({id = "chart",
        kind = "component", slot = "chart", height = 220, points = "chartPoints", leftDate = "leftDateText", rightDate = "rightDateText"}))
    if chart then
        check(string.find(emit.implementation(chart), "[TGTableRow componentRowWithIdentifier:@\"chart\" height:220 data:[TGTableChartData dataWithPoints:[source chartPoints] leftDate:[source leftDateText] rightDate:[source rightDateText]]]", 1, true) ~= nil,
            "a chart row is emitted with its points and dates as the slot data")
        check(string.find(emit.implementation(chart), '#import "TGTableChartData.h"', 1, true) ~= nil,
            "a screen with a chart imports its slot data class")
        check(string.find(emit.header(chart), "- (NSArray *)chartPoints;", 1, true) ~= nil
            and string.find(emit.header(chart), "- (NSString *)leftDateText;", 1, true) ~= nil
            and string.find(emit.header(chart), "- (NSString *)rightDateText;", 1, true) ~= nil,
            "the chart getters are declared on the data source with their types")
    end
    refuses("a chart needs its points", "device", with_row({id = "chart", kind = "component", slot = "chart", height = 220,
        leftDate = "a", rightDate = "b"}),
        {"row 'chart'", "a chart slot needs points = \"getter\""})
    local disclosed = accepts("a value row can show a disclosure chevron", "device", with_row({id = "model",
        kind = "value", title = {key = "Device.Model"}, value = "modelName", disclosure = true}))
    if disclosed then
        check(string.find(emit.implementation(disclosed), "styledWithTitleStyle:TGTableTextStyleDefault detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:YES]", 1, true) ~= nil,
            "a disclosed value row is emitted with its chevron")
    end
    refuses("a value row takes no text styles", "device", with_row({id = "model", kind = "value",
        title = {key = "Device.Model"}, value = "modelName", title_style = "bold17"}),
        {"row 'model'", "unknown field 'title_style'"})
    local tapped = accepts("a value row can be tapped while busy", "device", with_row({id = "policy", kind = "value",
        title = {key = "Device.Model"}, value = "modelName", action = "keepMediaPressed",
        enabled = "policyEnabled", busy = "isBusy"}))
    if tapped then
        local implementation = emit.implementation(tapped)
        check(string.find(implementation, "tappedWith:^{ [weakSource keepMediaPressed]; }]", 1, true) ~= nil,
            "a tapped value row is emitted with its action")
        check(string.find(implementation, "enabledWhen:", 1, true) ~= nil and string.find(implementation, "busyWhen:", 1, true) ~= nil,
            "a value row is emitted with its enabled and busy getters")
    end
    refuses("a copyable value row cannot be tapped", "device", (function ()
        local source = base()
        source.sections[1].rows[1] = {id = "model", kind = "value", title = {key = "Device.Model"},
            value = "modelName", copy = true, action = "openModel"}
        return source
    end)(), {"row 'model'", "a copyable row cannot also be tappable"})
    refuses("a value row enabled needs an action", "device", with_row({id = "model", kind = "value",
        title = {key = "Device.Model"}, value = "modelName", enabled = "canOpen"}),
        {"row 'model'", "enabled needs an action"})
    local headed = accepts("a section header takes a disk usage slot", "device", (function ()
        local source = base()
        source.sections[1].header_slot = {slot = "disk_usage", height = 18, total = "diskTotal", free = "diskFree", telegramBytes = "diskTelegramBytes"}
        return source
    end)())
    if headed then
        local implementation = emit.implementation(headed)
        check(string.find(implementation, "headerSlotData = [TGTableDiskUsageData dataWithTotal:", 1, true) ~= nil
            and string.find(implementation, " telegramBytes:[source diskTelegramBytes]]", 1, true) ~= nil
            and string.find(implementation, "headerSlotHeight = 18;", 1, true) ~= nil,
            "a header slot is emitted with its slot data and height")
    end
    local bare = accepts("a header slot takes a section without header text", "device", (function ()
        local source = base()
        source.sections[1].header = nil
        source.sections[1].header_slot = {slot = "disk_usage", height = 18, total = "diskTotal", free = "diskFree", telegramBytes = "diskTelegramBytes"}
        return source
    end)())
    if bare then
        check(string.find(emit.implementation(bare), "headerSlotHeight = 18;", 1, true) ~= nil,
            "a header slot in a section without header text is emitted with its height")
    end
    refuses("a header slot names a known slot", "device", (function ()
        local source = base()
        source.sections[1].header_slot = {slot = "calendar", height = 18}
        return source
    end)(), {"section 'hardware' header_slot", "slot must be one of call_summary, chart, disk_usage, location_map, profile, story_preview, got 'calendar'"})
    refuses("a header slot is as tall as its minimum", "device", (function ()
        local source = base()
        source.sections[1].header_slot = {slot = "disk_usage", height = 4, total = "a", free = "b", telegramBytes = "c"}
        return source
    end)(), {"section 'hardware' header_slot", "height must be a whole number of points, at least 8"})
    refuses("a header slot needs all its getters", "device", (function ()
        local source = base()
        source.sections[1].header_slot = {slot = "disk_usage", height = 18, total = "a", free = "b"}
        return source
    end)(), {"section 'hardware' header_slot", "a disk_usage slot needs telegramBytes"})
    local profiled = accepts("a section header takes a profile slot", "device", (function ()
        local source = base()
        source.sections[1].header_slot = {slot = "profile", height = 86, name = "profileName", status = "profileStatus", avatar = "profileAvatar"}
        return source
    end)())
    if profiled then
        local implementation = emit.implementation(profiled)
        check(string.find(implementation, "headerSlotData = [TGTableProfileHeaderData dataWithName:", 1, true) ~= nil
            and string.find(implementation, " avatar:", 1, true) ~= nil
            and string.find(implementation, "headerSlotHeight = 86;", 1, true) ~= nil,
            "a profile header slot is emitted with its name, status and avatar")
        check(string.find(implementation, '#import "TGTableProfileHeaderData.h"', 1, true) ~= nil,
            "a screen with a profile slot imports its slot data class")
        check(string.find(emit.header(profiled), "- (UIImage *)profileAvatar;", 1, true) ~= nil,
            "the profile avatar getter is declared on the data source as an image")
    end
    refuses("a profile slot needs its avatar", "device", (function ()
        local source = base()
        source.sections[1].header_slot = {slot = "profile", height = 86, name = "a", status = "b"}
        return source
    end)(), {"section 'hardware' header_slot", "a profile slot needs avatar"})
    local tabled = accepts("a screen takes a table header slot", "device", (function ()
        local source = base()
        source.table_header = {slot = "profile", height = 86, name = "profileName", status = "profileStatus", avatar = "profileAvatar"}
        return source
    end)())
    if tabled then
        local implementation = emit.implementation(tabled)
        check(string.find(implementation, "tableHeaderSlotData = [TGTableProfileHeaderData dataWithName:", 1, true) ~= nil
            and string.find(implementation, "tableHeaderSlotHeight = 86;", 1, true) ~= nil,
            "a table header slot is emitted with its slot data and height")
        check(string.find(implementation, '#import "TGTableProfileHeaderData.h"', 1, true) ~= nil,
            "a screen with a table header slot imports its slot data class")
        check(string.find(emit.header(tabled), "- (UIImage *)profileAvatar;", 1, true) ~= nil,
            "the table header avatar getter is declared on the data source as an image")
    end
    refuses("a table header slot names a known slot", "device", (function ()
        local source = base()
        source.table_header = {slot = "calendar", height = 86}
        return source
    end)(), {"screen 'device' table_header", "slot must be one of call_summary, chart, disk_usage, location_map, profile, story_preview, got 'calendar'"})
    refuses("a table header slot is as tall as its minimum", "device", (function ()
        local source = base()
        source.table_header = {slot = "profile", height = 40, name = "a", status = "b", avatar = "c"}
        return source
    end)(), {"screen 'device' table_header", "height must be a whole number of points, at least 60"})
    refuses("a table header slot needs all its getters", "device", (function ()
        local source = base()
        source.table_header = {slot = "profile", height = 86, name = "a", status = "b"}
        return source
    end)(), {"screen 'device' table_header", "a profile slot needs avatar"})
    local summarised = accepts("a section header takes a call summary slot", "device", (function ()
        local source = base()
        source.sections[1].header_slot = {slot = "call_summary", height = 76, title = "callTitle", status = "callStatus", live = "callIsLive"}
        return source
    end)())
    if summarised then
        local implementation = emit.implementation(summarised)
        check(string.find(implementation, "headerSlotData = [TGTableCallSummaryData dataWithTitle:", 1, true) ~= nil
            and string.find(implementation, " live:", 1, true) ~= nil
            and string.find(implementation, "headerSlotHeight = 76;", 1, true) ~= nil,
            "a call summary header slot is emitted with its title, status and live flag")
        check(string.find(implementation, '#import "TGTableCallSummaryData.h"', 1, true) ~= nil,
            "a screen with a call summary slot imports its slot data class")
        check(string.find(emit.header(summarised), "- (BOOL)callIsLive;", 1, true) ~= nil,
            "the call summary live getter is declared on the data source as a BOOL")
    end
    refuses("a call summary slot needs its live flag", "device", (function ()
        local source = base()
        source.sections[1].header_slot = {slot = "call_summary", height = 76, title = "a", status = "b"}
        return source
    end)(), {"section 'hardware' header_slot", "a call_summary slot needs live"})
    local previewed = accepts("a section header takes a story preview slot", "device", (function ()
        local source = base()
        source.sections[1].header_slot = {slot = "story_preview", height = 148, preview = "previewImage"}
        return source
    end)())
    if previewed then
        local implementation = emit.implementation(previewed)
        check(string.find(implementation, "headerSlotData = [TGTableStoryPreviewData dataWithPreview:", 1, true) ~= nil
            and string.find(implementation, "headerSlotHeight = 148;", 1, true) ~= nil,
            "a story preview header slot is emitted with its preview image")
        check(string.find(emit.header(previewed), "- (UIImage *)previewImage;", 1, true) ~= nil,
            "the story preview getter is declared on the data source as an image")
    end
    refuses("a story preview slot needs its image", "device", (function ()
        local source = base()
        source.sections[1].header_slot = {slot = "story_preview", height = 148}
        return source
    end)(), {"section 'hardware' header_slot", "a story_preview slot needs preview"})
    local bolded = accepts("a switch row takes a title style", "device", (function ()
        local source = base()
        source.copied = nil
        source.sections[1].rows[1] = {id = "calls", kind = "switch", title = {key = "Device.Model"}, on = "isOn",
            action = "setOn:", title_style = "bold17"}
        return source
    end)())
    if bolded then
        check(string.find(emit.implementation(bolded), "styledWithTitleStyle:TGTableTextStyleBold17", 1, true) ~= nil,
            "a switch row with a title style is emitted with it")
    end
    local linked = accepts("a disclosure row takes a title style", "device", (function ()
        local source = base()
        source.copied = nil
        source.sections[1].rows[1] = {id = "link", kind = "disclosure", title = {key = "Device.Model"},
            action = "openLink", title_style = "bold17"}
        return source
    end)())
    if linked then
        check(string.find(emit.implementation(linked), "styledWithTitleStyle:TGTableTextStyleBold17", 1, true) ~= nil,
            "a disclosure row with a title style is emitted with it")
    end
    refuses("a component is at least as tall as its minimum", "device", with_row({id = "map", kind = "component",
        slot = "location_map", height = 20, latitude = "a", longitude = "b"}),
        {"row 'map'", "height must be a whole number of points, at least 44"})
    refuses("a location map needs both coordinates", "device", with_row({id = "map", kind = "component",
        slot = "location_map", height = 160, latitude = "a"}),
        {"row 'map'", "a location_map slot needs longitude = \"getter\""})
    refuses("a component row has no title", "device", with_row({id = "map", kind = "component", title = {key = "Device.Model"},
        slot = "location_map", height = 160, latitude = "a", longitude = "b"}),
        {"row 'map'", "a component row has no title"})
    refuses("a location map takes only its declared coordinates", "device", with_row({id = "map", kind = "component",
        slot = "location_map", height = 160, latitude = "a", longitude = "b", zoom = "c"}),
        {"row 'map'", "unknown field 'zoom'"})
    local positive = (function ()
        local source = base()
        source.sections[1].footer = {source = "footerText"}
        source.sections[1].footer_positive = "isAvailable"
        return accepts("a section footer can be coloured positive by a getter", "device", source)
    end)()
    if positive then
        check(string.find(emit.implementation(positive), "Section.footerPositive = [source isAvailable];", 1, true) ~= nil,
            "the footer colour flag is read when the screen is built")
    end
    refuses("a positive footer needs a footer source", "device", (function ()
        local source = base()
        source.sections[1].footer = {key = "Device.Model"}
        source.sections[1].footer_positive = "isAvailable"
        return source
    end)(), {"footer_positive needs a footer that is a source"})
end
local function with_dynamic(section)
    local source = base()
    source.copied = nil
    source.sections[1] = section
    return source
end
local editing_list = accepts("a dynamic section moves and removes its rows and the screen takes an edit button", "device",
    (function ()
        local source = with_dynamic({id = "tiers", dynamic = "capabilityRows", reorder = "moveRowFrom:to:",
            remove = {setter = "removeRowAt:", title = {key = "Device.Model"}}})
        source.editable = true
        return source
    end)())
if editing_list then
    check(string.find(emit.implementation(editing_list), "tiersSection.reorderAction = ^(NSInteger from, NSInteger to) { [weakSource moveRowFrom:from to:to]; };", 1, true) ~= nil,
        "a reorder is emitted as a block moving the row from one index to the other")
    check(string.find(emit.implementation(editing_list), "tiersSection.removeAction = ^(NSInteger value) { [weakSource removeRowAt:value]; };", 1, true) ~= nil,
        "a remove is emitted as a block removing the row at the index")
    check(string.find(emit.implementation(editing_list), "tiersSection.removeTitle = TGStr_Device_Model();", 1, true) ~= nil,
        "a removable section names its swipe button")
    check(string.find(emit.implementation(editing_list), "screen.editable = YES;", 1, true) ~= nil,
        "an editable screen is emitted with its edit button")
    check(string.find(emit.header(editing_list), "- (void)moveRowFrom:(NSInteger)from to:(NSInteger)to;", 1, true) ~= nil,
        "a reorder is declared on the data source with two integer indexes")
    check(string.find(emit.header(editing_list), "- (void)removeRowAt:(NSInteger)value;", 1, true) ~= nil,
        "a remove is declared on the data source with one integer index")
end
refuses("reorder and remove need a dynamic section", "device", (function ()
    local source = base()
    source.sections[1].reorder = "moveRowFrom:to:"
    return source
end)(), {"section 'hardware'", "act on the rows of a dynamic section"})
refuses("a reorder names two keywords", "device", with_dynamic({id = "tiers", dynamic = "capabilityRows",
    reorder = "moveRowFrom"}), {"section 'tiers'", "reorder must name a method of the data source with two keywords"})
refuses("a remove names a setter taking the index", "device", with_dynamic({id = "tiers", dynamic = "capabilityRows",
    remove = {setter = "removeRowAt", title = {key = "Device.Model"}}}),
    {"section 'tiers' remove", "setter must name a setter of the data source taking one row index"})
refuses("a remove names its swipe title", "device", with_dynamic({id = "tiers", dynamic = "capabilityRows",
    remove = {setter = "removeRowAt:"}}), {"section 'tiers'", "needs a title for the swipe button"})
refuses("editable is true, false or left", "device", (function ()
    local source = base()
    source.editable = "yes"
    return source
end)(), {"editable must be true, false or left, got 'yes'"})
local left_edit = accepts("an edit button can sit on the left beside a right item", "device", (function ()
    local source = base()
    source.editable = "left"
    source.right = {title = {key = "Device.Model"}, action = "forget"}
    return source
end)())
if left_edit then
    local implementation = emit.implementation(left_edit)
    check(string.find(implementation, "screen.editableLeft = YES;", 1, true) ~= nil,
        "an edit button on the left is emitted as the left edit")
    check(string.find(implementation, "screen.editable = YES;", 1, true) ~= nil,
        "an edit button on the left is still an editable screen")
end
refuses("an edit button on the left needs no left bar item", "device", (function ()
    local source = base()
    source.editable = "left"
    source.left = {title = {key = "Device.Tier"}, action = "reset"}
    return source
end)(), {"a left bar item replaces the edit button"})
local checked_row = accepts("a value row shows a checkmark when its getter says so", "device", with_row({id = "model", kind = "value",
    title = {key = "Device.Model"}, value = "modelName", checked = "isNotifying"}))
if checked_row then
    check(string.find(emit.implementation(checked_row),
        '[[TGTableRow valueRowWithIdentifier:@"model" title:TGStr_Device_Model() detail:[source modelName] copyable:NO] checkedWhen:[source isNotifying]]',
        1, true) ~= nil, "a checked row is marked from its getter when the screen is built")
end
local destructive_row = accepts("a value row draws its title in the destructive colour when its getter says so", "device", with_row({id = "model",
    kind = "value", title = {key = "Device.Model"}, value = "modelName", destructive_title = "isNotifying"}))
if destructive_row then
    check(string.find(emit.implementation(destructive_row),
        '[[TGTableRow valueRowWithIdentifier:@"model" title:TGStr_Device_Model() detail:[source modelName] copyable:NO] destructiveTitleWhen:[source isNotifying]]',
        1, true) ~= nil, "a destructive title is decided from its getter when the screen is built")
end
refuses("a switch row takes no destructive title", "device", with_row({id = "notify", kind = "switch",
    title = {key = "Device.Tier"}, on = "isNotifying", action = "setNotifying:", destructive_title = "isNotifying"}),
    {"row 'notify'", "unknown field 'destructive_title'"})
refuses("a destructive title names a BOOL getter", "device", with_row({id = "model", kind = "subtitle",
    title = {key = "Device.Model"}, subtitle = {key = "Device.Tier"}, destructive_title = "isNotifying:"}),
    {"row 'model'", "destructive_title must name a BOOL getter of the data source"})
refuses("a switch row takes no checkmark", "device", with_row({id = "notify", kind = "switch",
    title = {key = "Device.Tier"}, on = "isNotifying", action = "setNotifying:", checked = "isNotifying"}),
    {"row 'notify'", "unknown field 'checked'"})
refuses("a checkmark names a BOOL getter", "device", with_row({id = "model", kind = "value",
    title = {key = "Device.Model"}, value = "modelName", checked = "isNotifying:"}),
    {"row 'model'", "checked must name a BOOL getter of the data source"})
local rich_source = base()
rich_source.sections[1].rich_footer = {source = "bodyText", link = "openLink:"}
local rich_section = accepts("a section ends in a rich footer whose links the screen handles", "device", rich_source)
if rich_section then
    local implementation = emit.implementation(rich_section)
    check(string.find(implementation, "hardwareSection.richFooter = [source bodyText];", 1, true) ~= nil,
        "a rich footer is read from its attributed text getter when the screen is built")
    check(string.find(implementation, "hardwareSection.richFooterLink = ^(NSDictionary *link) { [weakSource openLink:link]; };", 1, true) ~= nil,
        "a tapped link is handed to the link setter with its dictionary")
    local header = emit.header(rich_section)
    check(string.find(header, "- (NSAttributedString *)bodyText;", 1, true) ~= nil, "the rich footer getter is declared as an attributed text getter")
    check(string.find(header, "- (void)openLink:(NSDictionary *)link;", 1, true) ~= nil, "the link setter is declared with the link dictionary")
end
refuses("a rich footer takes no footer text", "device", (function ()
    local source = base()
    source.sections[1].footer = {key = "Device.Model"}
    source.sections[1].rich_footer = {source = "bodyText", link = "openLink:"}
    return source
end)(), {"section 'hardware'", "a footer text or a rich footer, not both"})
refuses("a rich footer needs a link setter", "device", (function ()
    local source = base()
    source.sections[1].rich_footer = {source = "bodyText"}
    return source
end)(), {"section 'hardware' rich_footer", "needs a source"})
refuses("a rich footer link names a setter", "device", (function ()
    local source = base()
    source.sections[1].rich_footer = {source = "bodyText", link = "openLink"}
    return source
end)(), {"link must name a setter taking one link dictionary"})
local status_list = accepts("a section names its loading, failed and empty footers", "device", with_dynamic({id = "tiers",
    dynamic = "capabilityRows", status = {loading = "isNotifying", loading_text = {key = "Device.Model"},
    failed = "loadFailed", failed_text = {key = "Device.Tier"}, empty_text = {key = "Device.Model"}}}))
if status_list then
    local implementation = emit.implementation(status_list)
    check(string.find(implementation, "tiersSection.loading = [source isNotifying];", 1, true) ~= nil,
        "a loading getter sets the section's loading state when the screen is built")
    check(string.find(implementation, "tiersSection.loadingFooter = TGStr_Device_Model();", 1, true) ~= nil,
        "a loading section shows its loading footer")
    check(string.find(implementation, "tiersSection.loadFailed = [source loadFailed];", 1, true) ~= nil,
        "a failed getter sets the section's failed state when the screen is built")
    check(string.find(implementation, "tiersSection.loadFailedFooter = TGStr_Device_Tier();", 1, true) ~= nil,
        "a failed section shows its error footer")
    check(string.find(implementation, "tiersSection.emptyFooter = TGStr_Device_Model();", 1, true) ~= nil,
        "a section with no rows shows its empty footer")
    check(string.find(emit.header(status_list), "- (BOOL)loadFailed;", 1, true) ~= nil,
        "a failed getter is declared on the data source as a BOOL")
end
refuses("a loading getter names its footer", "device", with_dynamic({id = "tiers", dynamic = "capabilityRows",
    status = {loading = "isNotifying"}}), {"section 'tiers' status", "needs loading_text"})
refuses("a failed getter names its footer", "device", with_dynamic({id = "tiers", dynamic = "capabilityRows",
    status = {failed = "loadFailed"}}), {"section 'tiers' status", "needs failed_text"})
refuses("a status names a footer", "device", with_dynamic({id = "tiers", dynamic = "capabilityRows", status = {}}),
    {"section 'tiers' status", "names a loading, failed or empty footer"})
refuses("a status takes its own fields", "device", with_dynamic({id = "tiers", dynamic = "capabilityRows",
    status = {spinner = true, empty_text = {key = "Device.Model"}}}), {"unknown field 'spinner'"})
refuses("a failed getter is a BOOL getter", "device", with_dynamic({id = "tiers", dynamic = "capabilityRows",
    status = {failed = "loadFailed:", failed_text = {key = "Device.Tier"}}}),
    {"section 'tiers' status", "failed must name a BOOL getter of the data source"})
local chat_avatar = accepts("an avatar row names a chat id with chat = true", "device", with_row({id = "chat", kind = "avatar",
    title = {key = "Device.Tier"}, subtitle = {source = "joined"}, avatar = {source = "chatId", chat = true}}))
if chat_avatar then
    check(string.find(emit.implementation(chat_avatar), "chatAvatarRowWithIdentifier:@\"chat\" title:TGStr_Device_Tier() subtitle:", 1, true) ~= nil
        and string.find(emit.implementation(chat_avatar), "chatId:[source chatId] action:nil]", 1, true) ~= nil,
        "a chat avatar row is emitted with the chat id from its getter")
    check(string.find(emit.header(chat_avatar), "- (int64_t)chatId;", 1, true) ~= nil,
        "a chat avatar getter is declared on the data source as an integer")
end
refuses("a chat avatar takes chat = true only", "device", with_row({id = "chat", kind = "avatar", title = {key = "Device.Tier"},
    avatar = {source = "chatId", chat = "yes"}}), {"row 'chat' avatar: chat must be true when it is given"})
refuses("an avatar takes its own fields", "device", with_row({id = "chat", kind = "avatar", title = {key = "Device.Tier"},
    avatar = {source = "chatId", photo = true}}), {"unknown field 'photo'"})
local paged_list = accepts("a dynamic section loads its next page when more pages remain", "device", with_dynamic({id = "tiers",
    dynamic = "capabilityRows", more = {available = "isNotifying", action = "loadMoreTiers"}}))
if paged_list then
    check(string.find(emit.implementation(paged_list), "tiersSection.hasMore = [source isNotifying];", 1, true) ~= nil,
        "a load-more section takes whether more pages remain when the screen is built")
    check(string.find(emit.implementation(paged_list), "tiersSection.loadMoreAction = ^{ [weakSource loadMoreTiers]; };", 1, true) ~= nil,
        "a load-more section loads the next page through its action")
    check(string.find(emit.header(paged_list), "- (void)loadMoreTiers;", 1, true) ~= nil,
        "a load-more action is declared on the data source with no argument")
end
refuses("a load-more section needs an available getter", "device", with_dynamic({id = "tiers", dynamic = "capabilityRows",
    more = {action = "loadMoreTiers"}}), {"section 'tiers' more", "needs an available getter"})
refuses("a load-more section needs an action", "device", with_dynamic({id = "tiers", dynamic = "capabilityRows",
    more = {available = "isNotifying"}}), {"section 'tiers' more", "needs an action selector"})
refuses("a load-more section takes its own fields", "device", with_dynamic({id = "tiers", dynamic = "capabilityRows",
    more = {available = "isNotifying", action = "loadMoreTiers", count = 20}}), {"unknown field 'count'"})
local picker = accepts("a picker scrolls to its checked row when it appears", "device", (function ()
    local source = base()
    source.sections[1].rows[1].checked = "isNotifying"
    source.reveal_checked = true
    return source
end)())
if picker then
    check(string.find(emit.implementation(picker), "screen.revealsChecked = YES;", 1, true) ~= nil,
        "a picker that reveals its checked row is emitted with the flag")
end
refuses("a picker without a checked row is refused", "device", (function ()
    local source = base()
    source.reveal_checked = true
    return source
end)(), {"reveal_checked needs a checked row to scroll to"})
refuses("reveal_checked is true or false", "device", (function ()
    local source = base()
    source.reveal_checked = "yes"
    return source
end)(), {"reveal_checked must be true or false, got 'yes'"})
local searched = accepts("a screen takes a search bar that reports each query", "device", (function ()
    local source = base()
    source.search = {placeholder = {key = "Device.Model"}, changed = "setQuery:"}
    return source
end)())
if searched then
    check(string.find(emit.implementation(searched), "screen.searchPlaceholder = TGStr_Device_Model();", 1, true) ~= nil,
        "a search bar takes its localized placeholder")
    check(string.find(emit.implementation(searched), "screen.searchChanged = ^(NSString *text) { [weakSource setQuery:text]; };", 1, true) ~= nil,
        "each query is reported to the data source's setter")
    check(string.find(emit.header(searched), "- (void)setQuery:(NSString *)text;", 1, true) ~= nil,
        "the query setter is declared on the data source taking the text")
end
refuses("a search needs a changed selector", "device", (function ()
    local source = base()
    source.search = {placeholder = {key = "Device.Model"}}
    return source
end)(), {"a search needs a changed selector"})
refuses("a search takes its own fields", "device", (function ()
    local source = base()
    source.search = {changed = "setQuery:", count = 3}
    return source
end)(), {"unknown field 'count'"})
refuses("a search names a setter taking the text", "device", (function ()
    local source = base()
    source.search = {changed = "setQuery"}
    return source
end)(), {"changed must name a setter taking one text"})
local introduced = accepts("a screen shows an intro above its sections", "device", (function ()
    local source = base()
    source.intro = {key = "Device.Model"}
    return source
end)())
if introduced then
    check(string.find(emit.implementation(introduced), "screen.intro = TGStr_Device_Model();", 1, true) ~= nil,
        "an intro takes its localized text")
end
refuses("an intro and a search both take the table header", "device", (function ()
    local source = base()
    source.intro = {key = "Device.Model"}
    source.search = {changed = "setQuery:"}
    return source
end)(), {"an intro and a search both take the table header"})
local submitted_search = accepts("a search can run an action when its key is pressed and show a status", "device", (function ()
    local source = base()
    source.search = {changed = "setQuery:", submitted = "runQuery", status = "queryStatus"}
    return source
end)())
check(string.find(emit.implementation(submitted_search), "screen.searchSubmitted = ^{ [weakSource runQuery]; };", 1, true) ~= nil,
    "the search key runs the submitted action of the source")
check(string.find(emit.implementation(submitted_search), "screen.searchStatus = [source queryStatus];", 1, true) ~= nil,
    "the search status is read from the source")
check(string.find(emit.header(submitted_search), "- (void)runQuery;", 1, true) ~= nil,
    "the source declares the submitted action")
check(string.find(emit.header(submitted_search), "- (NSString *)queryStatus;", 1, true) ~= nil,
    "the source declares the status getter returning a text")
refuses("a search submitted must name an action", "device", (function ()
    local source = base()
    source.search = {changed = "setQuery:", submitted = "Run"}
    return source
end)(), {"submitted must name an action"})
refuses("a search status must name a getter", "device", (function ()
    local source = base()
    source.search = {changed = "setQuery:", status = "Status"}
    return source
end)(), {"status must name a text getter"})
refuses("an intro is a localized text", "device", (function ()
    local source = base()
    source.intro = "Model"
    return source
end)(), {"intro: a localized text must be a table with a key"})
local refreshed = accepts("a screen refreshes when it is pulled down", "device", (function ()
    local source = base()
    source.refresh = {action = "refreshList"}
    return source
end)())
if refreshed then
    check(string.find(emit.implementation(refreshed), "screen.refreshAction = ^{ [weakSource refreshList]; };", 1, true) ~= nil,
        "a refresh runs its action on the data source")
    check(string.find(emit.header(refreshed), "- (void)refreshList;", 1, true) ~= nil,
        "the refresh action is declared on the data source with no argument")
end
refuses("a refresh needs an action", "device", (function ()
    local source = base()
    source.refresh = {}
    return source
end)(), {"a refresh needs an action selector"})
refuses("a refresh action takes no argument", "device", (function ()
    local source = base()
    source.refresh = {action = "refreshList:"}
    return source
end)(), {"no argument"})
refuses("a refresh is a table", "device", (function ()
    local source = base()
    source.refresh = "refreshList"
    return source
end)(), {"refresh must be a table with an action"})
refuses("a refresh takes its own fields", "device", (function ()
    local source = base()
    source.refresh = {action = "refreshList", title = {key = "Common.Done"}}
    return source
end)(), {"unknown field 'title'"})
local bar_items = accepts("a screen sets its left and right bar items", "device", (function ()
    local source = base()
    source.left = {title = {key = "Device.Model"}, action = "forget"}
    source.right = {title = {key = "Device.Tier"}, action = "reset"}
    return source
end)())
if bar_items then
    local implementation = emit.implementation(bar_items)
    check(string.find(implementation, "leftBarItem1.title = TGStr_Device_Model();", 1, true) ~= nil,
        "a left bar item is titled from its localized text")
    check(string.find(implementation, "leftBarItem1.action = ^{ [weakSource forget]; };", 1, true) ~= nil,
        "a left bar item runs its action on the data source")
    check(string.find(implementation, "rightBarItem1.title = TGStr_Device_Tier();", 1, true) ~= nil,
        "a right bar item is titled from its localized text")
    check(string.find(implementation, "rightBarItem1.action = ^{ [weakSource reset]; };", 1, true) ~= nil,
        "a right bar item runs its action on the data source")
    check(string.find(implementation, "rightBarItem1.bold = YES;", 1, true) ~= nil,
        "a right bar item is bold by default")
    check(string.find(implementation, "leftBarItem1.bold = NO;", 1, true) ~= nil,
        "a left bar item is not bold by default")
    check(string.find(implementation, "screen.rightBarItems = @[ rightBarItem1 ];", 1, true) ~= nil,
        "a single right bar item is set as a list of one")
    check(string.find(emit.header(bar_items), "- (void)reset;", 1, true) ~= nil,
        "a bar action is declared on the data source with no argument")
end
local bar_list = accepts("a screen sets a list of right bar items", "device", (function ()
    local source = base()
    source.right_items = {
        {title = {key = "Device.Model"}, action = "forget", bold = false},
        {title = {key = "Device.Tier"}, action = "reset"},
    }
    return source
end)())
if bar_list then
    local implementation = emit.implementation(bar_list)
    check(string.find(implementation, "rightBarItem1.bold = NO;", 1, true) ~= nil,
        "a bar item in a list can be set not bold")
    check(string.find(implementation, "rightBarItem2.bold = YES;", 1, true) ~= nil,
        "a later bar item in a list is bold by default")
    check(string.find(implementation, "screen.rightBarItems = @[ rightBarItem1, rightBarItem2 ];", 1, true) ~= nil,
        "a list of right bar items is set in its order")
end
refuses("a bar item takes one bar item or a list, not both", "device", (function ()
    local source = base()
    source.right = {title = {key = "Device.Tier"}, action = "reset"}
    source.right_items = {{title = {key = "Device.Model"}, action = "forget"}}
    return source
end)(), {"give one bar item or a list of bar items, not both"})
refuses("a bar item list is not empty", "device", (function ()
    local source = base()
    source.right_items = {}
    return source
end)(), {"must be a non-empty list of bar items"})
local enabled_bar = accepts("a bar item is enabled from a getter", "device", (function ()
    local source = base()
    source.right = {title = {key = "Device.Tier"}, action = "reset", enabled = "resetAllowed"}
    return source
end)())
if enabled_bar then
    local implementation = emit.implementation(enabled_bar)
    check(string.find(implementation, "rightBarItem1.enabled = [weakSource resetAllowed];", 1, true) ~= nil,
        "a bar item's enabled state is read from its getter when the screen is built")
    check(string.find(emit.header(enabled_bar), "- (BOOL)resetAllowed;", 1, true) ~= nil,
        "a bar item's enabled getter is declared on the data source as a BOOL")
end
local hidden_bar = accepts("a bar item is shown only while its getter is true", "device", (function ()
    local source = base()
    source.right = {title = {key = "Device.Tier"}, action = "reset", visible = "isShowingReset"}
    return source
end)())
if hidden_bar then
    check(string.find(emit.implementation(hidden_bar), "rightBarItem1.hidden = ![weakSource isShowingReset];", 1, true) ~= nil,
        "a bar item's visible getter is read when the screen is built and hides the item while it is false")
    check(string.find(emit.header(hidden_bar), "- (BOOL)isShowingReset;", 1, true) ~= nil,
        "a bar item's visible getter is declared on the data source as a BOOL")
end
local bold_bar = accepts("a bar item is bold from a getter", "device", (function ()
    local source = base()
    source.right = {title = {key = "Device.Tier"}, action = "reset", bold = "isResetBold"}
    return source
end)())
if bold_bar then
    check(string.find(emit.implementation(bold_bar), "rightBarItem1.bold = [weakSource isResetBold];", 1, true) ~= nil,
        "a bar item's bold is read from its getter when the screen is built")
    check(string.find(emit.header(bold_bar), "- (BOOL)isResetBold;", 1, true) ~= nil,
        "a bar item's bold getter is declared on the data source as a BOOL")
end
refuses("a bar item's bold is true, false or a getter", "device", (function ()
    local source = base()
    source.right = {title = {key = "Device.Tier"}, action = "reset", bold = 1}
    return source
end)(), {"bold must be true, false or a BOOL getter of the data source"})
refuses("a bar item's visible needs a title to hide", "device", (function ()
    local source = base()
    source.right = {busy = "isSaving", visible = "isShowingReset"}
    return source
end)(), {"visible hides a bar item with a title and an action"})
refuses("a bar item's enabled state must name a BOOL getter", "device", (function ()
    local source = base()
    source.right = {title = {key = "Device.Tier"}, action = "reset", enabled = "Reset Allowed"}
    return source
end)(), {"must name a BOOL getter of the data source"})
refuses("a left bar item replaces the done button", "device", (function ()
    local source = base()
    source.done = true
    source.left = {title = {key = "Device.Model"}, action = "forget"}
    return source
end)(), {"a left bar item replaces the done button"})
refuses("a right bar item replaces the edit button", "device", (function ()
    local source = base()
    source.editable = true
    source.right = {title = {key = "Device.Model"}, action = "forget"}
    return source
end)(), {"a right bar item replaces the edit button"})
refuses("an action needs a title", "device", (function ()
    local source = base()
    source.right = {action = "forget"}
    return source
end)(), {"an action needs a title"})
refuses("a title needs an action", "device", (function ()
    local source = base()
    source.right = {title = {key = "Device.Model"}}
    return source
end)(), {"a bar item with a title needs an action"})
refuses("a bar item needs a title, an action or a busy getter", "device", (function ()
    local source = base()
    source.right = {enabled = "resetAllowed"}
    return source
end)(), {"needs a title and an action, or a busy getter"})
local busy_bar = accepts("a bar item shows a spinner from a getter", "device", (function ()
    local source = base()
    source.right = {busy = "resetRunning"}
    return source
end)())
if busy_bar then
    local implementation = emit.implementation(busy_bar)
    check(string.find(implementation, "rightBarItem1.busy = [weakSource resetRunning];", 1, true) ~= nil,
        "a busy bar item is read from its getter when the screen is built")
    check(string.find(implementation, "rightBarItem1.title", 1, true) == nil,
        "a bar item with only a busy getter has no title")
    check(string.find(emit.header(busy_bar), "- (BOOL)resetRunning;", 1, true) ~= nil,
        "a busy getter is declared on the data source as a BOOL")
end
refuses("a bar item takes its own fields", "device", (function ()
    local source = base()
    source.right = {title = {key = "Device.Model"}, action = "forget", icon = "gear"}
    return source
end)(), {"unknown field 'icon'"})
local hidden = accepts("a row may be shown by a BOOL getter", "device", with_row({id = "model", kind = "value",
    title = {key = "Device.Model"}, value = "modelName", visible = "showModel"}))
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
    title = {key = "Device.Model"}, value = "modelName", visible = "setShown:"}),
    {"row 'model'", "visible must name a BOOL getter"})
refuses("a visibility getter used as a text getter elsewhere is refused", "device", (function ()
    local source = base()
    table.insert(source.sections[1].rows, {id = "tier", kind = "value", title = {key = "Device.Tier"},
        value = "tierName", visible = "modelName"})
    return source
end)(), {"selector 'modelName' is used as a text getter and as a BOOL getter"})

local fidelity_model = accepts("a screen names its fidelity preset", "device", full())
if fidelity_model then
    check(fidelity_model.fidelity.separator == "TGTableSeparatorGrouped" and fidelity_model.fidelity.alignment == "TGTableAlignmentSystem"
        and fidelity_model.fidelity.link_highlight == "TGTableLinkHighlightSystem" and fidelity_model.fidelity.appear == "TGTableAppearReload"
        and fidelity_model.fidelity.untitled_header == "8" and fidelity_model.fidelity.untitled_footer == "1"
        and fidelity_model.fidelity.row_height == "44",
        "the preset's settings and metrics are recorded as generated expressions")
    check(string.find(emit.implementation(fidelity_model),
        "fidelity:TGTableFidelityMake(TGTableSeparatorGrouped, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearReload, 8, 1, 44)];",
        1, true) ~= nil, "the screen is built with its fidelity expression")
end

refuses("a screen without fidelity is refused", "device", (function ()
    local source = base()
    source.fidelity = nil
    return source
end)(), {"screen 'device'", "must name its fidelity preset"})

refuses("a fidelity table is refused, a preset name is required", "device", (function ()
    local source = base()
    source.fidelity = {separator = "grouped", alignment = "system", link_highlight = "system", appear = "reload"}
    return source
end)(), {"screen 'device': fidelity is a preset name from tokens/fidelity.lua, a table of settings is not allowed"})

refuses("an unknown fidelity preset is refused", "device", (function ()
    local source = base()
    source.fidelity = "grouped"
    return source
end)(), {"screen 'device': fidelity preset 'grouped' is not in tokens/fidelity.lua"})

refuses("a white link highlight needs a link row", "device", (function ()
    local source = base()
    source.fidelity = "passcode_lock"
    return source
end)(), {"screen 'device': a white link highlight needs a link row, the highlight of the original"})

local whiteLink = accepts("a white link highlight with a link row is accepted", "device", (function ()
    local source = full()
    source.fidelity = "passcode_lock"
    table.insert(source.sections[1].rows, {id = "link", kind = "link", title = {key = "Device.Tier"},
        tone = "accent", action = "openTier"})
    return source
end)())
if whiteLink then
    check(string.find(emit.implementation(whiteLink), "TGTableLinkHighlightWhite, TGTableAppearReload, 8, 1, 44)];", 1, true) ~= nil,
        "a white link highlight is emitted as the white setting")
end

refuses_run("a preset with a setting that is not stated is refused", function ()
    return describe.fidelity_presets({x = {separator = "system", alignment = "system", link_highlight = "system",
        appear = "keep", untitled_header = 8, untitled_footer = 1}})
end, {"fidelity preset 'x': row_height must be stated"})

refuses_run("a preset with a value outside its choices is refused", function ()
    return describe.fidelity_presets({x = {separator = "red", alignment = "system", link_highlight = "system",
        appear = "keep", untitled_header = 8, untitled_footer = 1, row_height = 44}})
end, {"fidelity preset 'x': separator must be grouped or none or system, got 'red'"})

refuses_run("a preset with an unknown setting is refused", function ()
    return describe.fidelity_presets({x = {separator = "system", alignment = "system", link_highlight = "system",
        appear = "keep", untitled_header = 8, untitled_footer = 1, row_height = 44, colour = "red"}})
end, {"fidelity preset 'x': unknown field 'colour'"})

refuses_run("a negative height in a preset is refused", function ()
    return describe.fidelity_presets({x = {separator = "system", alignment = "system", link_highlight = "system",
        appear = "keep", untitled_header = -2, untitled_footer = 1, row_height = 44}})
end, {"fidelity preset 'x': untitled_header must be a height in points or uikit, got '-2'"})

local uikit = accepts_run("a preset may leave a height to UIKit", function ()
    return describe.fidelity_presets({x = {separator = "system", alignment = "system", link_highlight = "system",
        appear = "keep", untitled_header = "uikit", untitled_footer = 1, row_height = "uikit"}}).x
end)
if uikit then
    check(uikit.untitled_header == "TGTableFidelityUIKit" and uikit.row_height == "TGTableFidelityUIKit" and uikit.untitled_footer == "1",
        "uikit is recorded as the runtime sentinel and points stay points")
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

local function component_screen(row)
    return {
        style = "grouped",
        title = {key = "Device.Model"},
        copied = {key = "Device.Copied"},
        fidelity = "device_info",
        sections = {
            {id = "hardware", header = {key = "Device.Hardware"}, rows = {row}},
        },
    }
end

local function expanded(source)
    return library.expand(source, LIBRARY, "screen 'device'")
end

local valueRow = accepts_run("a value_row component expands into the value row it describes", function ()
    return describe.screen("device", expanded(component_screen({component = "value_row", id = "model",
        title = {key = "Device.Model"}, value = "modelName", copy = true})), ENGLISH, PRESETS)
end)
if valueRow then
    check(valueRow.sections[1].rows[1].kind == "value" and valueRow.sections[1].rows[1].copy == true
        and valueRow.sections[1].rows[1].id == "model", "the expanded row keeps its kind, id and copy flag")
end

accepts_run("a row component may leave its optional visibility out", function ()
    local source = component_screen({component = "destructive_row", id = "go", title = {key = "Device.Tier"}, action = "go"})
    source.copied = nil
    return describe.screen("device", expanded(source), ENGLISH, PRESETS)
end)

refuses_run("an unknown component is refused", function ()
    return expanded(component_screen({component = "nope", id = "model"}))
end, {"screen 'device': unknown component 'nope'"})

refuses_run("a parameter the component does not take is refused", function ()
    return expanded(component_screen({component = "value_row", id = "model", title = {key = "Device.Model"},
        value = "modelName", copy = true, colour = "red"}))
end, {"component 'value_row'", "has no parameter 'colour'"})

refuses_run("a missing parameter is refused", function ()
    return expanded(component_screen({component = "value_row", id = "model", title = {key = "Device.Model"}, copy = true}))
end, {"component 'value_row'", "needs parameter 'value'"})

refuses_run("a parameter of the wrong type is refused", function ()
    return expanded(component_screen({component = "value_row", id = "model", title = {key = "Device.Model"},
        value = "modelName", copy = "yes"}))
end, {"parameter 'copy' must be true or false"})

refuses_run("an identifier parameter that is not snake case is refused", function ()
    return expanded(component_screen({component = "value_row", id = "Model", title = {key = "Device.Model"},
        value = "modelName", copy = true}))
end, {"parameter 'id' must be of type identifier, got 'Model'"})

refuses_run("a localized parameter given as text is refused", function ()
    return expanded(component_screen({component = "value_row", id = "model", title = "Device.Model",
        value = "modelName", copy = true}))
end, {"parameter 'title' must be a localized text"})

refuses_run("a placeholder outside a component is refused", function ()
    return library.expand({title = "$x"}, LIBRARY, "screen 'device'")
end, {"the placeholder $x is only valid inside a component"})

refuses_run("a section component cannot be used as a row", function ()
    return expanded(component_screen({component = "rows_section", id = "x", footer = {key = "Device.Model"}, rows = {}}))
end, {"component 'rows_section' is a section and cannot be used as a row"})

refuses_run("a row component cannot be used as a section", function ()
    local source = component_screen({component = "value_row", id = "model", title = {key = "Device.Model"},
        value = "modelName", copy = true})
    source.sections[1] = {component = "value_row", id = "model", title = {key = "Device.Model"}, value = "modelName", copy = true}
    return expanded(source)
end, {"component 'value_row' is a row and cannot be used as a section"})

local lone = library.new({}, {value_row = LIBRARY.components.value_row, destructive_row = LIBRARY.components.destructive_row})
library.expand({rows = {{component = "value_row", id = "model", title = {key = "Device.Model"}, value = "modelName", copy = false}}},
    lone, "screen 'device'")
local unusedNames = library.unused(lone)
check(#unusedNames == 1 and unusedNames[1] == "destructive_row", "a component no screen invokes is reported as unused")

refuses_run("a component with an unknown parameter type is refused", function ()
    return library.parse_component("c", scratch('function component() return {kind = "row", params = {a = "colour"}, template = {id = "$a"}} end'))
end, {"component 'c' parameter 'a' has unknown type 'colour'"})

refuses_run("a component template may not use an undeclared parameter", function ()
    return library.parse_component("c", scratch('function component() return {kind = "row", params = {a = "identifier"}, template = {id = "$a", title = "$b"}} end'))
end, {"component 'c' template uses undeclared parameter 'b'"})

refuses_run("a declared component parameter that its template does not use is refused", function ()
    return library.parse_component("c", scratch('function component() return {kind = "row", params = {a = "identifier", b = "getter"}, template = {id = "$a"}} end'))
end, {"component 'c' parameter 'b' is not used by its template"})

refuses_run("a component must declare its kind", function ()
    return library.parse_component("c", scratch('function component() return {kind = "widget", params = {a = "identifier"}, template = {id = "$a"}} end'))
end, {"component 'c' must declare kind row or section"})

refuses_run("a component with a call in it is refused", function ()
    return library.parse_component("c", scratch('function component() return {kind = "row", params = {}, template = {}, extra = os.time()} end'))
end, {"expressions, calls, indexing and method calls are not allowed"})

local realScreens = library.screens(ROOT)
local function listed_source(section_list, section_index)
    local source = base()
    source.copied = nil
    source.sections = nil
    source.section_list = section_list
    source.section_index = section_index
    return source
end

local listed = accepts("a screen can take a dynamic section list and an index alone", "device",
    listed_source("sectionList", "indexTitles"))
local listed_implementation = emit.implementation(listed)
local listed_header = emit.header(listed)
check(string.find(listed_implementation, "for (TGTableSection *section in [source sectionList]) {", 1, true) ~= nil,
    "a dynamic section list is added to the screen in the builder")
check(string.find(listed_implementation, "screen.sectionIndexTitles = [source indexTitles];", 1, true) ~= nil,
    "the section index titles are set on the screen from the source")
check(string.find(listed_header, "- (NSArray *)sectionList;", 1, true) ~= nil,
    "the source declares the section list getter returning an array")
check(string.find(listed_header, "- (NSArray *)indexTitles;", 1, true) ~= nil,
    "the source declares the index titles getter returning an array")
refuses("a screen with neither sections nor a section list is refused", "device", (function ()
    local source = base()
    source.sections = nil
    return source
end)(), {"a screen needs at least one section or a section_list getter"})
refuses("a section list must name a getter", "device", listed_source("Sections", nil),
    {"section_list must name a getter of the data source returning the sections"})
refuses("an index must name a getter", "device", listed_source("sectionList", "Index"),
    {"section_index must name a getter of the data source returning the index titles"})
refuses("sections must be a list", "device", (function ()
    local source = base()
    source.sections = "hardware"
    return source
end)(), {"sections must be a list of sections"})

local function segmented_source(segmented)
    local source = base()
    source.segmented = segmented
    return source
end

local bar = accepts("a screen can take a segmented bar in its header", "device",
    segmented_source({items = "tabTitles", selected = "selectedTab", touch = "up",select = "selectTab:", style = "buttonGroup"}))
local bar_implementation = emit.implementation(bar)
check(string.find(bar_implementation, "screen.segmentedTitles = [source tabTitles];", 1, true) ~= nil,
    "the segment titles are read from the source")
check(string.find(bar_implementation, "screen.segmentedSelected = [source selectedTab];", 1, true) ~= nil,
    "the selected segment is read from the source")
check(string.find(bar_implementation, "screen.segmentedAction = ^(NSInteger value) { [weakSource selectTab:value]; };", 1, true) ~= nil,
    "a tapped segment calls the select setter with its index")
check(string.find(bar_implementation, "screen.segmentedInTop", 1, true) == nil,
    "a header segmented bar is not moved to the top bar")
check(string.find(bar_implementation, "__weak id<", 1, true) ~= nil,
    "a segmented bar alone declares the weak source its select block calls")
local top_bar = accepts("a screen can take a segmented bar in its top bar", "device",
    segmented_source({items = "tabTitles", selected = "selectedTab", touch = "up",select = "selectTab:", placement = "top", style = "buttonGroup"}))
check(string.find(emit.implementation(top_bar), "screen.segmentedInTop = YES;", 1, true) ~= nil,
    "a top bar segmented control is marked for the navigation bar")
check(string.find(emit.header(bar), "- (NSArray *)tabTitles;", 1, true) ~= nil,
    "the source declares the segment titles getter")
check(string.find(emit.header(bar), "- (NSInteger)selectedTab;", 1, true) ~= nil,
    "the source declares the selected segment getter")
check(string.find(emit.header(bar), "- (void)selectTab:(NSInteger)value;", 1, true) ~= nil,
    "the source declares the select setter taking the index")
refuses("a segmented bar needs its select setter", "device",
    segmented_source({items = "tabTitles", selected = "selectedTab", touch = "up",style = "buttonGroup"}),
    {"a segmented bar needs items, selected, select and style"})
refuses("a segmented bar is placed in the header, the top bar or the body bar", "device",
    segmented_source({items = "tabTitles", selected = "selectedTab", touch = "up",select = "selectTab:", placement = "bottom", style = "buttonGroup"}),
    {"placement must be header, top or bar"})
refuses("a segmented select must name a setter", "device",
    segmented_source({items = "tabTitles", selected = "selectedTab", touch = "up",select = "selectTab", style = "buttonGroup"}), {"select must name a setter"})
local scope_bar = accepts("a screen can take scope plates, divided", "device",
    segmented_source({items = "tabTitles", selected = "selectedTab", touch = "up",select = "selectTab:", style = "scopePlates", divided = true}))
check(string.find(emit.implementation(scope_bar), "screen.segmentedStyle = TGSegmentedStyleScopePlates;", 1, true) ~= nil,
    "scope plates are named to the table screen by their style constant")
check(string.find(emit.implementation(scope_bar), "screen.segmentedDivided = YES;", 1, true) ~= nil,
    "divided scope plates are marked for the table screen")
check(string.find(emit.implementation(bar), "screen.segmentedDivided", 1, true) == nil,
    "a segmented bar that is not divided is not marked divided")
refuses("a segmented bar takes one of the closed list of styles", "device",
    segmented_source({items = "tabTitles", selected = "selectedTab", touch = "up",select = "selectTab:", style = "chipRow"}),
    {"style must be buttonGroup, scopePlates or pillTabs"})
refuses("a segmented bar needs a style", "device",
    segmented_source({items = "tabTitles", selected = "selectedTab", touch = "up",select = "selectTab:"}),
    {"a segmented bar needs items, selected, select and style"})
refuses("only scope plates may be divided", "device",
    segmented_source({items = "tabTitles", selected = "selectedTab", touch = "up",select = "selectTab:", style = "buttonGroup", divided = true}),
    {"divided only applies to scopePlates"})
local body_bar = accepts("a screen can take a segmented bar above its table", "device",
    segmented_source({items = "tabTitles", selected = "selectedTab", touch = "up",select = "selectTab:", placement = "bar", background = "plate", inset = 10, style = "buttonGroup"}))
check(string.find(emit.implementation(body_bar), "screen.segmentedInBar = YES;", 1, true) ~= nil,
    "a body bar segmented control is marked for the table screen's bar")
check(string.find(emit.implementation(body_bar), "screen.segmentedBarBackground = TGSegmentedBarBackgroundPlate;", 1, true) ~= nil,
    "the body bar background is named by its constant")
check(string.find(emit.implementation(body_bar), "screen.segmentedBarInset = 10;", 1, true) ~= nil,
    "the body bar inset is declared by the screen")
check(string.find(emit.implementation(body_bar), "screen.segmentedShownAbove", 1, true) == nil,
    "a body bar without shown_above is always shown")
check(string.find(emit.implementation(body_bar), "screen.segmentedInTop", 1, true) == nil,
    "a body bar is not moved to the navigation bar")
local filtered_bar = accepts("a body bar can declare the segment count it shows above", "device",
    segmented_source({items = "tabTitles", selected = "selectedTab", touch = "up",select = "selectTab:", placement = "bar", background = "plate", inset = 8, shown_above = 2, style = "buttonGroup"}))
check(string.find(emit.implementation(filtered_bar), "screen.segmentedShownAbove = 2;", 1, true) ~= nil,
    "the shown_above count is declared for the table screen")
refuses("a body bar needs a background", "device",
    segmented_source({items = "tabTitles", selected = "selectedTab", touch = "up",select = "selectTab:", placement = "bar", inset = 10, style = "buttonGroup"}),
    {"a bar needs background plate, list or scope, got 'nil'"})
refuses("a body bar background is one of the closed list", "device",
    segmented_source({items = "tabTitles", selected = "selectedTab", touch = "up",select = "selectTab:", placement = "bar", background = "chrome", inset = 10, style = "buttonGroup"}),
    {"a bar needs background plate, list or scope, got 'chrome'"})
refuses("a body bar needs an inset", "device",
    segmented_source({items = "tabTitles", selected = "selectedTab", touch = "up",select = "selectTab:", placement = "bar", background = "plate", style = "buttonGroup"}),
    {"a bar needs an inset of zero points or more"})
refuses("a background only applies to a body bar", "device",
    segmented_source({items = "tabTitles", selected = "selectedTab", touch = "up",select = "selectTab:", background = "plate", style = "buttonGroup"}),
    {"background, inset and shown_above only apply to a bar placement"})
local down_bar = accepts("a screen can take a segmented bar that fires on touch down", "device",
    segmented_source({items = "tabTitles", selected = "selectedTab", touch = "down", select = "selectTab:", style = "buttonGroup"}))
check(string.find(emit.implementation(down_bar), "screen.segmentedTouchDown = YES;", 1, true) ~= nil,
    "a touch down segmented bar is marked for the table screen")
check(string.find(emit.implementation(bar), "screen.segmentedTouchDown", 1, true) == nil,
    "a touch up segmented bar is not marked touch down")
refuses("a segmented bar declares when its touch fires", "device",
    segmented_source({items = "tabTitles", selected = "selectedTab", select = "selectTab:", style = "buttonGroup"}),
    {"touch must be down or up, got 'nil'"})
refuses("a segmented touch is down or up", "device",
    segmented_source({items = "tabTitles", selected = "selectedTab", touch = "press", select = "selectTab:", style = "buttonGroup"}),
    {"touch must be down or up, got 'press'"})
refuses("shown_above is a whole number", "device",
    segmented_source({items = "tabTitles", selected = "selectedTab", touch = "up",select = "selectTab:", placement = "bar", background = "plate", inset = 8, shown_above = 1.5, style = "buttonGroup"}),
    {"shown_above must be a whole number of segments zero or more"})

local function bottom_source(bottom)
    local source = base()
    source.bottom_button = bottom
    return source
end

local bottom = accepts("a screen can take a bottom button with an enabled getter", "device",
    bottom_source({title = "joinTitle", action = "joinPressed", enabled = "canJoin"}))
local bottom_implementation = emit.implementation(bottom)
check(string.find(bottom_implementation, "screen.bottomButtonTitle = [source joinTitle];", 1, true) ~= nil,
    "the bottom button title is read from the source")
check(string.find(bottom_implementation, "screen.bottomButtonAction = ^{ [weakSource joinPressed]; };", 1, true) ~= nil,
    "a tapped bottom button calls the action")
check(string.find(bottom_implementation, "screen.bottomButtonEnabled = [source canJoin];", 1, true) ~= nil,
    "the bottom button enabled state is read from the source")
check(string.find(emit.header(bottom), "- (NSString *)joinTitle;", 1, true) ~= nil,
    "the source declares the title getter returning a text")
check(string.find(emit.header(bottom), "- (BOOL)canJoin;", 1, true) ~= nil,
    "the source declares the enabled getter returning a BOOL")
check(string.find(emit.header(bottom), "- (void)joinPressed;", 1, true) ~= nil,
    "the source declares the bottom button action")
local plain_bottom = accepts("a bottom button without an enabled getter keeps the screen default", "device",
    bottom_source({title = "joinTitle", action = "joinPressed"}))
check(string.find(emit.implementation(plain_bottom), "bottomButtonEnabled", 1, true) == nil,
    "a bottom button without an enabled getter leaves the enabled state to the screen")
local removing_bottom = accepts("a bottom button can be destructive", "device",
    bottom_source({title = "removeTitle", action = "removePressed", destructive = "removing"}))
if removing_bottom then
    check(string.find(emit.implementation(removing_bottom), "screen.bottomButtonDestructive = [source removing];", 1, true) ~= nil,
        "a destructive bottom button reads its style from the source")
    check(string.find(emit.header(removing_bottom), "- (BOOL)removing;", 1, true) ~= nil,
        "the source declares the destructive bottom button getter")
end
local adding_bottom = accepts("a bottom button can be positive", "device",
    bottom_source({title = "addTitle", action = "addPressed", positive = "adding"}))
if adding_bottom then
    check(string.find(emit.implementation(adding_bottom), "screen.bottomButtonPositive = [source adding];", 1, true) ~= nil,
        "a positive bottom button reads its style from the source")
    check(string.find(emit.header(adding_bottom), "- (BOOL)adding;", 1, true) ~= nil,
        "the source declares the positive bottom button getter")
end
local empty_image = accepts("an empty state can show an image from a getter", "device", (function ()
    local source = base()
    source.empty_state = {title = "emptyTitle", image = "emptyImage"}
    return source
end)())
if empty_image then
    check(string.find(emit.implementation(empty_image), "screen.emptyImage = [source emptyImage];", 1, true) ~= nil,
        "an empty state reads its image from the source")
    check(string.find(emit.header(empty_image), "- (UIImage *)emptyImage;", 1, true) ~= nil,
        "the source declares the empty state image getter")
end
check(string.find(emit.implementation(plain_bottom), "bottomButtonDestructive", 1, true) == nil,
    "a bottom button without a destructive getter keeps the neutral style")
check(string.find(emit.implementation(plain_bottom), "bottomButtonPositive", 1, true) == nil,
    "a bottom button without a positive getter keeps the neutral style")
refuses("a bottom button needs a title getter", "device",
    bottom_source({action = "joinPressed"}), {"a bottom button needs a title getter and an action"})
refuses("a bottom button needs an action", "device",
    bottom_source({title = "joinTitle"}), {"a bottom button needs a title getter and an action"})
refuses("a bottom button title must name a getter", "device",
    bottom_source({title = "Join", action = "joinPressed"}), {"title must name a text getter"})
refuses("a bottom button action must name an action", "device",
    bottom_source({title = "joinTitle", action = "Join:"}), {"action must name an action"})
refuses("a bottom button takes only its fields", "device",
    bottom_source({title = "joinTitle", action = "joinPressed", hidden = "hiddenNow"}), {"unknown field 'hidden'"})
refuses("a bottom button must be a table", "device",
    bottom_source("joinPressed"), {"bottom_button must be a table"})
local hidden_bottom = accepts("a screen can hide its bottom button with a getter", "device",
    bottom_source({title = "joinTitle", action = "joinPressed", visible = "needsJoin"}))
check(string.find(emit.implementation(hidden_bottom), "screen.bottomButtonHidden = ![source needsJoin];", 1, true) ~= nil,
    "the bottom button is hidden while its visible getter is false")
check(string.find(emit.header(hidden_bottom), "- (BOOL)needsJoin;", 1, true) ~= nil,
    "the source declares the visible getter returning a BOOL")
refuses("a bottom button visible getter must name a getter", "device",
    bottom_source({title = "joinTitle", action = "joinPressed", visible = "Join"}), {"visible must name a BOOL getter"})

check(#realScreens == 0, "the  Lua screens are found under screens/ in their area folders; business_location, business_start_page, bot_search, chat_links, close_friends, storage_downloads, similar_bots, chat_list_layout, folder_icon, similar_channels, phone_label, notification_tone, security_step, text_size, story_settings, direct_messages_settings, bot_verification, time_zone_picker, common_groups, link_joins, old_channels, seen_by, group_permissions, hidden_stories, prepaid_giveaways, bot_commands, paid_reactors, gift_value_info, story_contact_picker, search_calendar, scheduled_messages, blocked_users, invite_friends, profile_audio_picker, country_picker, chat_theme, direct_messages, folder_chat_picker, story_message_picker, privacy_contact_picker, new_group_members, chat_events_spam, chat_id_picker, chat_events_other, saved_messages_tag_filter, connected_websites, group_add_members, notification_exceptions, saved_messages_tags, story_viewers, storage_chat, public_forwards, poll_option_voters, stars_list, wallpaper_gradient, contacts, quick_reply_list, chat_folder_link_preview, calls, notification_sounds, premium_list, reaction_list, app_language, story_list, group_members, appearance, colour, owned_sets, story_menu, upgraded_gift_info, saved_messages, business_connected_bot, business_opening_hours, call_detail, group_call, chat_events_filter, poll_vote_statistics, secret_chat, topic_info, topics, invite_links, supergroup_usernames, edit_profile, profile_audio, profile_boosts, account_usernames, age_verification, auto_download, autosave, device, folder_editor, folder_list, frozen_account, privacy_rule, proxy, session_detail, sessions, terms_of_service, two_step, web_browser_settings, collectible_info, premium_overview, prepaid_giveaway_editor, stars_detail, sticker_set_editor, file_details, story_post_options, data_usage, group_public_link, emoji_keywords, public_post_search, member_rights, account_settings, gift_premium, auto_download_kind, data, wallpaper, stars, passcode, business_message, emoji_status_picker, proxy_edit, chat_background, notifications, privacy, root, message_info, profile_statistics, chat_events, forward_picker, poll_composer, chat_list, media, stickers, profile, search, storage and new_contact are uigen TSX specs")
for _, entry in ipairs(realScreens) do
    accepts_run("the migrated screen " .. entry.name .. " generates", function ()
        local source = library.expand(entry.description, LIBRARY, "screens/" .. entry.area .. ".lua")
        return describe.screen(entry.name, source, REAL_ENGLISH, PRESETS, TYPES)
    end)
end
local PLAIN_SETTINGS_PAGES = {blocked_users = true, close_friends = true, hidden_stories = true, privacy_contact_picker = true}
for _, entry in ipairs(realScreens) do
    if string.find(entry.area, "^settings/") then
        local model = describe.screen(entry.name, library.expand(entry.description, LIBRARY, "screens/" .. entry.area .. ".lua"), REAL_ENGLISH, PRESETS, TYPES)
        check((model.table_style == "TGTableStylePlain") == (PLAIN_SETTINGS_PAGES[entry.name] == true),
            "the settings page " .. entry.name .. " is grouped unless it was a plain table before the migration")
    end
end
local unusedReal = {}
for _, name in ipairs(library.unused(LIBRARY)) do
    if os.isfile(path.join(ROOT, "components", name .. ".lua")) then
        unusedReal[#unusedReal + 1] = name
    end
end
check(#unusedReal == 0, "every component under components/ is used by a migrated screen")

local function lint_refuses(label, text, fragment)
    refuses_run(label, function ()
        return library.parse_description("screens/lint", scratch(text))
    end, {fragment})
end

lint_refuses("a description with string concatenation is refused",
    'function description() return {title = {key = "A.B"} .. "x"} end', "string concatenation is not allowed")
lint_refuses("a description with a conditional is refused",
    'function description() if true then return {} end return {} end', "'if' is not allowed")
lint_refuses("a description with a loop is refused",
    'function description() for i = 1, 2 do end return {} end', "'for' is not allowed")
lint_refuses("a description with a call is refused",
    'function description() return {title = tostring(1)} end', "expressions, calls, indexing and method calls")
lint_refuses("a description with arithmetic is refused",
    'function description() return {row_height = 44 + 1} end', "expressions, calls, indexing and method calls")
lint_refuses("a description with a bare name is refused",
    'function description() return {title = Device} end', "'Device' is a bare name")
lint_refuses("a description with a comment is refused",
    'function description() return {} end -- note', "comments and long strings are not allowed")
lint_refuses("a description with a comparison is refused",
    'function description() return {a = 1 == 1} end', "comparisons are not allowed")
lint_refuses("a description with a local is refused",
    'local x = 1 function description() return {} end', "'local' is not allowed")
lint_refuses("a description with a $ placeholder is refused",
    'function description() return {title = "$x"} end', "a $ placeholder is only valid inside a component")
lint_refuses("a file without description() is refused",
    'return {}', "description() must be defined")
accepts_run("a description with only literals is accepted", function ()
    return library.parse_description("screens/lint", scratch('function description() return {style = "grouped", x = true, y = false, z = nil} end'))
end)

local REGISTRY_HEADERS = {
    TGPrivacyRuleViewController = {"TGPrivacyViewController.h"},
    TGSplit = {"TGSplitA.h", "TGSplitB.h"},
    TGStorageViewController = {"TGStorageViewController.h"},
}

local function registration(list)
    return function ()
        return registry.check(list, REGISTRY_HEADERS)
    end
end

local registered = accepts_run("a custom registration of a declared class is accepted", registration({
    {class = "TGPrivacyRuleViewController", kind = "custom", reason = "a privacy chart, not a table of rows"},
}))
if registered then
    check(registered[1].header == "TGPrivacyViewController.h", "a registration names the header that declares its class")
    local implementation = registry.implementation(registered)
    check(string.find(implementation, '#import "TGPrivacyViewController.h"', 1, true) ~= nil,
        "the registry imports the header that declares each class")
    check(string.find(implementation, "\t\t[TGPrivacyRuleViewController class],", 1, true) ~= nil,
        "the registry lists each class as a Class value")
end
refuses_run("a custom registration of an undeclared class is refused", registration({{class = "TGMissing", kind = "custom", reason = "x"}}),
    {"no header in src declares @interface TGMissing"})
refuses_run("a class declared in two headers is refused", registration({{class = "TGSplit", kind = "pending"}}),
    {"TGSplit is declared in more than one header: TGSplitA.h, TGSplitB.h"})
refuses_run("a kind other than custom or pending is refused", registration({{class = "TGStorageViewController", kind = "generated"}}),
    {"kind must be custom or pending, got 'generated'"})
refuses_run("a registration with an unknown field is refused", registration({{class = "TGStorageViewController", kind = "custom", header = "x.h", reason = "x"}}),
    {"unknown field 'header'"})
refuses_run("a class without the TG prefix is refused", registration({{class = "Storage", kind = "custom", reason = "x"}}),
    {"class must be a TG class name, got 'Storage'"})
refuses_run("a class listed twice is refused", registration({{class = "TGStorageViewController", kind = "custom", reason = "x"},
    {class = "TGStorageViewController", kind = "custom", reason = "x"}}), {"repeats class 'TGStorageViewController'"})
refuses_run("an empty registry is refused", registration({}), {"lists no screens"})
refuses_run("a custom screen without a reason is refused", registration({{class = "TGStorageViewController", kind = "custom"}}),
    {"a custom screen needs a one-line reason"})
refuses_run("a custom reason is one line", registration({{class = "TGStorageViewController", kind = "custom", reason = "two\nlines"}}),
    {"a custom screen needs a one-line reason"})
refuses_run("a pending screen takes no reason", registration({{class = "TGStorageViewController", kind = "pending", reason = "later"}}),
    {"only a custom screen takes a reason"})
local mixed = accepts_run("a pending screen is listed without a reason and left out of the custom registry", registration({
    {class = "TGPrivacyRuleViewController", kind = "pending"},
    {class = "TGStorageViewController", kind = "custom", reason = "a storage chart, not a table of rows"},
}))
if mixed then
    check(#mixed == 1 and mixed[1].class == "TGStorageViewController", "only the custom screens reach the registry")
end

local TABLE_BASE = "TGTableScreenController"
local function table_source(name, text)
    return {name = name, text = text}
end
local BASE_HEADER = table_source("TGTableScreenController.h",
    "@interface TGTableScreenController : UITableViewController\n@property (nonatomic, readonly) TGTableScreen *screen;\n@end\n")
local BASE_PRIVATE = table_source("TGTableScreenController.m",
    "@interface TGTableScreenController ()\n@property (nonatomic, strong) UISearchBar *searchBar;\n@property (nonatomic, copy) void (^completion)(void);\n@end\n")
local function table_tree(...)
    local files = {BASE_HEADER, BASE_PRIVATE}
    for _, file in ipairs({...}) do
        table.insert(files, file)
    end
    return hierarchy.collisions(files, TABLE_BASE)
end

local clash = table_tree(table_source("TGChatListViewController.h",
    "@interface TGChatListViewController : TGTableScreenController\n@end\n"),
    table_source("TGChatListViewControllerInternal.h",
    "@interface TGChatListViewController ()\n@property (nonatomic, strong) NSMutableDictionary *searchBar;\n@end\n"))
check(#clash == 1 and clash[1] == "TGChatListViewControllerInternal.h: TGChatListViewController declares property 'searchBar', which TGTableScreenController also declares",
    "a subclass property named like a base private property is reported")

local screen_clash = table_tree(table_source("TGStorageViewController.h",
    "@interface TGStorageViewController : TGTableScreenController\n@property (nonatomic, strong) id screen;\n@end\n"))
check(#screen_clash == 1 and string.find(screen_clash[1], "declares property 'screen'", 1, true) ~= nil,
    "a subclass redeclaring the base public property is reported")

local block_clash = table_tree(table_source("TGPickerViewController.h",
    "@interface TGPickerViewController : TGTableScreenController\n@property (nonatomic, copy) void (^completion)(NSString *value);\n@end\n"))
check(#block_clash == 1 and string.find(block_clash[1], "declares property 'completion'", 1, true) ~= nil,
    "a block property name is read from its caret form")

local chain_clash = table_tree(
    table_source("TGOuterViewController.h", "@interface TGOuterViewController : TGTableScreenController\n@property (nonatomic, assign) BOOL rowState;\n@end\n"),
    table_source("TGInnerViewController.h", "@interface TGInnerViewController : TGOuterViewController\n@property (nonatomic, assign) BOOL rowState;\n@end\n"))
check(#chain_clash == 1 and chain_clash[1] == "TGInnerViewController.h: TGInnerViewController declares property 'rowState', which TGOuterViewController also declares",
    "a property repeated down a chain of subclasses is reported against the class above it")

local unrelated = table_tree(table_source("TGUnrelatedObject.h",
    "@interface TGUnrelatedObject : NSObject\n@property (nonatomic, strong) id searchBar;\n@end\n"))
check(#unrelated == 0, "a class outside the table controller tree may reuse a base property name")

local renamed = table_tree(table_source("TGRenamedViewController.h",
    "@interface TGRenamedViewController : TGTableScreenController\n@property (nonatomic, strong) id chatSearchBar;\n@end\n"))
check(#renamed == 0, "a subclass with a distinct property name is accepted")

local function typed_source(typed, rows)
    local source = base()
    source.copied = nil
    source.typed = typed
    source.sections[1].rows = rows
    return source
end

local typed_session = {session = "TDSession"}
local typed_screen = accepts("a typed session reads its switch, visibility and values", "device", typed_source(typed_session, {
    {id = "calls", kind = "switch", title = {key = "Device.Tier"}, on = "session.canAcceptCalls", action = "setAcceptsCalls:"},
    {id = "current", kind = "value", title = {key = "Device.Tier"}, value = "session.deviceModel", visible = "session.isCurrent"},
    {id = "logged", kind = "value", title = {key = "Device.Tier"}, value = {source = "session.logInDate", format = "date", missing = {key = "Device.Model"}}},
}))
if typed_screen then
    local header = emit.header(typed_screen)
    local implementation = emit.implementation(typed_screen)
    check(string.find(header, "@class TDSession;", 1, true) ~= nil, "a typed screen forward declares its TDLib class")
    check(string.find(header, "- (nonnull TDSession *)session;", 1, true) ~= nil, "a typed object is declared as a nonnull getter of the data source")
    check(string.find(header, "canAcceptCalls", 1, true) == nil, "a typed property is not declared as a getter of the data source")
    check(string.find(implementation, '#import "TDSession.h"', 1, true) ~= nil, "a typed screen imports its TDLib class")
    check(string.find(implementation, "[source session].canAcceptCalls", 1, true) ~= nil, "a typed switch reads the property directly")
    check(string.find(implementation, "if ([source session].isCurrent)", 1, true) ~= nil, "a typed visibility reads the property directly")
    check(string.find(implementation, "[source session].deviceModel", 1, true) ~= nil, "a typed value reads the property directly")
    check(string.find(implementation, "TGTableFormatDate([source session].logInDate", 1, true) ~= nil, "a typed timestamp is formatted from the property")
    check(string.find(implementation, "valueForKey", 1, true) == nil and string.find(implementation, "objectForKey", 1, true) == nil,
        "a typed screen reads no dictionary or key-value path")
end

refuses("a typed property with a wrong name is refused", "device", typed_source(typed_session, {
    {id = "current", kind = "value", title = {key = "Device.Tier"}, value = "session.deviceModell"},
}), {"TDSession has no property 'deviceModell'"})

refuses("a typed switch on a string property is refused", "device", typed_source(typed_session, {
    {id = "calls", kind = "switch", title = {key = "Device.Tier"}, on = "session.deviceModel", action = "setAcceptsCalls:"},
}), {"'session.deviceModel' is String, a Bool is needed"})

refuses("a typed date on a string property is refused", "device", typed_source(typed_session, {
    {id = "logged", kind = "value", title = {key = "Device.Tier"}, value = {source = "session.deviceModel", format = "date", missing = {key = "Device.Model"}}},
}), {"'session.deviceModel' is String, an int32 or int64 timestamp is needed"})

refuses("a typed name that is not a TDLib class is refused", "device", typed_source({session = "TDNothing"}, {
    {id = "current", kind = "value", title = {key = "Device.Tier"}, value = "session.deviceModel"},
}), {"typed session: 'TDNothing' is not a TDLib class"})

refuses("a typed name must name a TDLib class", "device", typed_source({session = "Session"}, {
    {id = "current", kind = "value", title = {key = "Device.Tier"}, value = "session.deviceModel"},
}), {"must name a TDLib class such as \"TDSession\""})

refuses("a typed class with several constructors is refused", "device", typed_source({device = "TDSessionDeviceType"}, {
    {id = "current", kind = "value", title = {key = "Device.Tier"}, value = "device.kind"},
}), {"'TDSessionDeviceType' has several constructors"})

refuses("a path with no typed name declared is refused", "device", typed_source(nil, {
    {id = "calls", kind = "switch", title = {key = "Device.Tier"}, on = "session.canAcceptCalls", action = "setAcceptsCalls:"},
}), {"the screen declares no typed 'session'"})

refuses("a path naming an undeclared typed name is refused", "device", typed_source(typed_session, {
    {id = "calls", kind = "switch", title = {key = "Device.Tier"}, on = "device.canAcceptCalls", action = "setAcceptsCalls:"},
}), {"the screen declares no typed 'device'"})

if failures > 0 then
    raise(string.format("screens self-test: %d of %d check(s) failed", failures, checks))
end
print(string.format("screens self-test passed: %d check(s)", checks))

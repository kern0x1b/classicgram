local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local checker = import("spec.checker", {rootdir = path.join(ROOT, "uigen")})
local dts = import("spec.dts", {rootdir = path.join(ROOT, "uigen")})

local checks, failures = 0, 0

local function expect(condition, label, detail)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        io.write("FAIL " .. label .. (detail and (": " .. detail) or "") .. "\n")
    end
end

local function attempt(fn, a, b, c)
    local result, failure
    try {
        function () result = fn(a, b, c) end,
        catch {
            function (err) failure = tostring(err or "failed") end
        }
    }
    if failure then
        return false, failure
    end
    return true, result
end

local function contains(messages, fragment)
    for _, message in ipairs(messages) do
        if message:find(fragment, 1, true) then
            return true
        end
    end
    return false
end

local catalog = checker.load_catalog(path.join(ROOT, "uigen", "schema", "catalog.json"))

local function run(source, label)
    local ok, report = attempt(checker.check_source, source, label .. ".tsx", catalog)
    if ok then
        return report
    end
    return nil, report
end

local function screen(contract, body)
    return "export const contract: ScreenContract = " .. contract .. ";\nexport default (\n  <Screen title=\"Test\">" .. body .. "</Screen>\n);\n"
end

local BASE = '{content: {t: "text", on: "bool"}}'

local fixture_path = path.join(ROOT, "uigen", "tests", "fixtures", "venue.tsx")
local fixture, fixture_failure = run(io.readfile(fixture_path), "venue")
expect(fixture ~= nil, "the venue fixture is checked", fixture_failure)
if fixture then
    expect(#fixture.errors == 0, "the venue fixture has no errors", table.concat(fixture.errors, "; "))
    expect(fixture.delegates.setAddressText and fixture.delegates.setAddressText.payload == "string", "setAddressText takes a string")
    expect(fixture.delegates.setPointOff and fixture.delegates.setPointOff.payload == "none", "setPointOff takes nothing")
    expect(fixture.delegates.pickedLocation and fixture.delegates.pickedLocation.payload == "result", "pickedLocation takes a target's result")
    expect(fixture.delegates.pickedLocation and table.concat(fixture.delegates.pickedLocation.args, ",") == "latitude,longitude", "pickedLocation takes the result's fields, typed")
    expect(fixture.delegates.clearLocation and fixture.delegates.clearLocation.payload == "none", "clearLocation takes nothing")
    local bridges = {}
    for _, bridge in ipairs(fixture.bridges) do
        bridges[bridge.name] = bridge
    end
    expect(bridges.loadWithCompletion and bridges.loadWithCompletion.kind == "load", "the load bridge is found")
    expect(bridges.saveAddress and #bridges.saveAddress.args == 4, "the save bridge takes its four content fields")
    expect(bridges.deleteRowShownWithAddressText and bridges.deleteRowShownWithAddressText.kind == "derived", "the derived bridge is found")
    expect(fixture.actions.save == true, "the save action is declared")

    local module_dts = dts.emit_uigen(catalog)
    expect(module_dts:find("export interface CellProps extends CommonProps {", 1, true) ~= nil, "CellProps is declared")
    expect(module_dts:find("export interface ViewProps extends CommonProps {", 1, true) ~= nil, "a View kind does not clash with the common props")
    expect(module_dts:find("    title: TextValue;", 1, true) ~= nil, "a required prop is not optional")
    expect(module_dts:find('    accessory?: "none" | "disclosure" | "switch" | "checkmark" | "avatar" | "link" | "choice";', 1, true) ~= nil, "an enum prop lists its options")
    expect(module_dts:find("KeyboardAvoidingView", 1, true) == nil, "an unsupported component is not an intrinsic element")

    local screen_dts = dts.emit_screen(fixture, "Venue")
    for _, expected in ipairs({
        "saveAddress(addressText: string, latitude: number, longitude: number, hasPoint: boolean): SaveResult;",
        "loadWithCompletion(): LoadResult<VenueContent>;",
        "deleteRowShownWithAddressText(addressText: string, hasPoint: boolean): boolean;",
        "setAddressText(payload: string): void;",
        "setPointOff(): void;",
        "pickedLocation(latitude: number, longitude: number): void;",
        "clearLocation(): void;",
    }) do
        expect(screen_dts:find(expected, 1, true) ~= nil, "the screen declares " .. expected)
    end
end

local positives = {
    {"generator state is typed", BASE, '<Cell title="x" value={dto.canSave} />'},
    {"a list row reads the item", '{content: {rows: {list: "item"}}, item: {key: "text"}}', '<FlatList data={dto.rows} keyExtractor="key"><Cell title={item.key} /></FlatList>'},
    {"a target result is an object", '{content: {t: "text", sticker: "object"}, targets: {Picker: {class: "P", init: [], params: [], result: {selector: "onPick", args: ["sticker"]}}}}', '<Cell title="x" onPress={{navigate: {to: "Picker", onResult: delegate.pickSticker}}} />'},
    {"a text input returns to the next field", BASE, '<TextInput value={dto.t} onChangeText={delegate.p} returns="next" />'},
    {"a list row picks its item", '{content: {rows: {list: "item"}}, item: {key: "text"}}', '<FlatList data={dto.rows} keyExtractor="key"><Cell title={item.key} onPress={{pick: true}} /></FlatList>'},
    {"a section status", BASE,'<Section status={{loading: {key: "x"}, failed: {key: "y"}, empty: {key: "z"}}}><Cell title="x" /></Section>'},
    {"a switch that requests and alerts", BASE, '<Cell title="x" accessory="switch" value={dto.on} onValueChange={{request: {call: delegate.setOn, onSuccess: ["reload"], onFailure: ["alert"], alert: {key: "x"}}}} />'},
    {"a press that requests with a confirm", BASE, '<Cell title="x" onPress={{request: {call: delegate.drop, onSuccess: ["reload", "pop"], confirm: {title: {key: "a"}, message: {key: "b"}, button: {key: "c"}}}}} />'},
    {"a press that prompts for text", BASE, '<Cell title="x" onPress={{request: {call: delegate.rename, onSuccess: ["reload"], prompt: {title: {key: "a"}, message: {key: "b"}, placeholder: {key: "c"}, button: {key: "d"}, keyboard: "number", initial: dto.t}}}} />'},
    {"a localized title with a text argument", BASE, '<Cell title={{key: "x", args: [{format: "text", source: dto.t}]}} />'},
    {"a localized title with two text arguments", BASE, '<Cell title={{key: "x", args: [{format: "text", source: dto.t}, {format: "text", source: dto.t}]}} />'},
    {"a section footer with a text argument", BASE, '<Section footer={{key: "x", args: [{format: "text", source: dto.t}]}}><Cell title="x" /></Section>'},
    {"a status footer with a text argument", BASE, '<Section status={{loading: {key: "x", args: [{format: "text", source: dto.t}]}}}><Cell title="x" /></Section>'},
    {"a press that requests with no policy", BASE, '<Cell title="x" onPress={{request: {call: delegate.run}}} />'},
}

local refusals = {
    {"unknown kind", BASE, '<Banner title="x" />', "<Banner> is not a catalog component"},
    {"unsupported component", BASE, '<KeyboardAvoidingView />', "<KeyboardAvoidingView> is not supported: "},
    {"unknown prop", BASE, '<Cell title="x" colour="red" />', "<Cell> has no prop 'colour'"},
    {"enum value outside its options", BASE, '<Cell title="x" accessory="fancy" />', "expects one of none, disclosure, switch, checkmark"},
    {"bool prop given text", BASE, '<Cell title="x" value="yes" />', "expects true, false or a bool binding"},
    {"text prop bound to a bool", BASE, '<Cell title={dto.on} />', "dto.on is bool, expected text"},
    {"undeclared dto field", BASE, '<Cell title={dto.nope} />', "dto.nope is not in the contract content"},
    {"item outside a list", BASE, '<Cell title={item.name} />', "item is only bound inside a list template"},
    {"missing required prop", BASE, '<Cell accessory="none" />', "<Cell> requires prop 'title'"},
    {"children on a leaf", BASE, '<Cell title="x"><Text>a</Text></Cell>', "<Cell> takes no children"},
    {"prop set twice", BASE, '<Cell title="x" title="y" />', "duplicate attribute 'title'"},
    {"event object with a bad select", BASE, '<Cell title="x" onPress={{select: "yes"}} />', "select takes true"},
    {"select that is false", BASE, '<Cell title="x" onPress={{select: false}} />', "select takes true"},
    {"select outside a list", BASE, '<Cell title="x" onPress={{select: true}} />', "select is only in a FlatList row"},
    {"pick outside a list", BASE, '<Cell title="x" onPress={{pick: true}} />', "pick is only in a FlatList row"},
    {"pick that is false", BASE, '<Cell title="x" onPress={{pick: false}} />', "pick takes true"},
    {"title style that is not a known style", BASE, '<Cell title="x" accessory="checkmark" value={dto.on} titleStyle="italic" onPress={delegate.p} />', "expects one of default, system, bold17"},
    {"element inside Text", BASE, '<Text><Cell title="x" /></Text>', "<Text> takes text and bindings, not elements"},
    {"text inside Section", BASE, '<Section>hello</Section>', "text and values are only allowed inside <Text>"},
    {"list prop given text", BASE, '<FlatList data={dto.t}><Cell title="x" /></FlatList>', "dto.t is text, expected a list"},
    {"one delegate, two payloads", BASE, '<TextInput value={dto.t} onChangeText={delegate.p} /><Cell title="x" onValueChange={delegate.p} />', "delegate.p is used with payloads string and bool"},
    {"delegate that is also a bridge", '{content: {t: "text"}, load: {bridge: "run"}}', '<Cell title="x" onPress={delegate.run} />', "delegate.run is also a contract bridge method"},
    {"two bridges with one name", '{content: {t: "text"}, load: {bridge: "run"}, save: {bridge: "run"}}', '<Cell title="x" />', "bridge 'run' is used twice"},
    {"pending contract key", '{content: {t: "text"}, select: {}}', '<Cell title="x" />', "the contract key 'select' is not in this checker yet"},
    {"unknown contract key", '{content: {t: "text"}, flavour: {}}', '<Cell title="x" />', "the contract has no key 'flavour'"},
    {"load that is not an object", '{content: {t: "text"}, load: "run"}', '<Cell title="x" />', "'load' takes an object"},
    {"load key that is not known", '{content: {t: "text"}, load: {bridge: "run", retries: 2}}', '<Cell title="x" />', "load has no key 'retries'"},
    {"load without a bridge", '{content: {t: "text"}, load: {failed: {toast: {key: "x"}}}}', '<Cell title="x" />', "load needs bridge: the method name"},
    {"save args that are not content", '{content: {t: "text"}, save: {bridge: "put", args: ["ghost"]}}', '<Cell title="x" />', "save.args names content fields, and ghost is not one"},
    {"derived that is not content", '{content: {t: "text"}, derived: {ghost: {bridge: "g"}}}', '<Cell title="x" />', "derived 'ghost' is not in the contract content"},
    {"list without an item", '{content: {rows: {list: "item"}}}', '<Cell title="x" />', "'rows' is a list, and the contract declares no item"},
    {"list that names another type", '{content: {rows: {list: "row"}}, item: {id: "text"}}', '<Cell title="x" />', "a list names the contract item"},
    {"list in an item", '{content: {rows: {list: "item"}}, item: {key: {list: "item"}}}', '<Cell title="x" />', "'key' is text, bool, int, int64, double or object"},
    {"item field named id", '{content: {rows: {list: "item"}}, item: {id: "text"}}', '<FlatList data={dto.rows} keyExtractor="id"><Cell title={item.id} /></FlatList>', "'id' is reserved in an item, and an item cannot use it"},
    {"item field named selected", '{content: {rows: {list: "item"}}, item: {selected: "bool"}}', '<FlatList data={dto.rows} keyExtractor="selected"><Cell title="x" /></FlatList>', "'selected' is reserved in an item"},
    {"a list as a save arg", '{content: {rows: {list: "item"}}, item: {key: "text"}, save: {bridge: "put", args: ["rows"]}}', '<Cell title="x" />', "save.args cannot take the list rows"},
    {"a list as a result arg", '{content: {rows: {list: "item"}}, item: {key: "text"}, targets: {Picker: {class: "P", init: [], params: [], result: {selector: "onPick", args: ["rows"]}}}}', '<Cell title="x" onPress={{navigate: {to: "Picker", onResult: delegate.p}}} />', "result arg rows is a list"},
    {"list derived", '{content: {rows: {list: "item"}}, item: {key: "text"}, derived: {rows: {bridge: "rowsValue"}}}', '<Cell title="x" />', "derived 'rows' returns text, bool or a number, not a list"},
    {"a result arg outside the content", '{content: {t: "text"}, targets: {Picker: {class: "P", init: [], params: [], result: {selector: "onPick", args: ["x"]}}}}', '<Cell title="x" onPress={{navigate: {to: "Picker", onResult: delegate.p}}} />', "result arg x is not in the contract content"},
    {"one delegate, a string and a result", '{content: {t: "text"}, targets: {Picker: {class: "P", init: [], params: [], result: {selector: "onPick", args: ["t"]}}}}', '<TextInput value={dto.t} onChangeText={delegate.p} /><Cell title="x" onPress={{navigate: {to: "Picker", onResult: delegate.p}}} />', "delegate.p is used with payloads string and result"},
    {"returns is next or done", BASE, '<TextInput value={dto.t} onChangeText={delegate.p} returns="later" />', "returns is next or done"},
    {"status with an unknown key", BASE, '<Section status={{later: {key: "x"}}}><Cell title="x" /></Section>', "status has no key 'later'"},
    {"status text that is a plain string", BASE, '<Section status={{loading: "Loading"}}><Cell title="x" /></Section>', "status loading takes {key:"},
    {"status that is not an object", BASE, '<Section status="loading"><Cell title="x" /></Section>', "expects {loading, failed, empty, loadingWhen, failedWhen}"},
    {"a request that is not an object", BASE, '<Cell title="x" onPress={{request: "run"}} />', "request takes an object with call and the optional fields"},
    {"a request without a call", BASE, '<Cell title="x" onPress={{request: {onSuccess: ["pop"]}}} />', "request needs call: delegate.<name>"},
    {"a request whose call is not a delegate", BASE, '<Cell title="x" onPress={{request: {call: dto.t}}} />', "call names a delegate method"},
    {"a request key that is not known", BASE, '<Cell title="x" onPress={{request: {call: delegate.run, retries: 2}}} />', "request has no key 'retries'"},
    {"a request policy that is not known", BASE, '<Cell title="x" onPress={{request: {call: delegate.run, onSuccess: ["toast"]}}} />', "a request policy is reload, pop or alert"},
    {"a request policy listed twice", BASE, '<Cell title="x" onPress={{request: {call: delegate.run, onSuccess: ["pop", "pop"]}}} />', "the request policy pop is listed once"},
    {"request policies that are not a list", BASE, '<Cell title="x" onPress={{request: {call: delegate.run, onFailure: "pop"}}} />', "onFailure takes a list of reload, pop or alert"},
    {"an alert policy with no alert text", BASE, '<Cell title="x" onPress={{request: {call: delegate.run, onFailure: ["alert"]}}} />', "an alert policy needs alert: the text"},
    {"an alert text with no alert policy", BASE, '<Cell title="x" onPress={{request: {call: delegate.run, alert: {key: "x"}}}} />', "alert is given but no policy shows an alert"},
    {"a request that confirms and prompts", BASE, '<Cell title="x" onPress={{request: {call: delegate.run, confirm: {button: {key: "a"}}, prompt: {message: {key: "b"}, button: {key: "c"}}}}} />', "a request confirms or prompts, not both"},
    {"a switch that confirms", BASE, '<Cell title="x" accessory="switch" value={dto.on} onValueChange={{request: {call: delegate.setOn, confirm: {button: {key: "a"}}}}} />', "a switch cannot confirm"},
    {"a switch that prompts", BASE, '<Cell title="x" accessory="switch" value={dto.on} onValueChange={{request: {call: delegate.setOn, prompt: {message: {key: "b"}, button: {key: "c"}}}}} />', "a switch cannot prompt"},
    {"a prompt with no button", BASE, '<Cell title="x" onPress={{request: {call: delegate.run, prompt: {message: {key: "b"}}}}} />', "prompt needs message and button, both text"},
    {"a prompt keyboard that is not known", BASE, '<Cell title="x" onPress={{request: {call: delegate.run, prompt: {message: {key: "b"}, button: {key: "c"}, keyboard: "email"}}}} />', "expects one of text, number"},
    {"a prompt initial that is not a binding", BASE, '<Cell title="x" onPress={{request: {call: delegate.run, prompt: {message: {key: "b"}, button: {key: "c"}, initial: "x"}}}} />', "initial takes a text binding"},
    {"a request beside select", BASE, '<Cell title="x" onPress={{select: true, request: {call: delegate.run}}} />', "a request event has only the request key"},
    {"a request and a plain call on one delegate", BASE, '<Cell title="x" onPress={delegate.run} /><Cell title="y" onPress={{request: {call: delegate.run}}} />', "delegate.run is used with a request and a plain call"},
    {"args that are not a list", BASE, '<Cell title={{key: "x", args: dto.t}} />', "args expects a list of"},
    {"a text argument with a date format", BASE, '<Cell title={{key: "x", args: [{format: "date", source: dto.t, missing: {key: "y"}}]}} />', "dto.t is text, expected int or int64 for a date argument"},
    {"a date argument with no missing text", '{content: {t: "text", n: "int"}}','<Cell title={{key: "x", args: [{format: "date", source: dto.n}]}} />', "a date argument needs missing"},
    {"a text argument that reads a bool", BASE, '<Cell title={{key: "x", args: [{format: "text", source: dto.on}]}} />', "dto.on is bool, expected text"},
    {"a text argument with a missing text", BASE, '<Cell title={{key: "x", args: [{format: "text", source: dto.t, missing: {key: "y"}}]}} />', "missing is for a date or relative argument"},
    {"a text argument with no source", BASE, '<Cell title={{key: "x", args: [{format: "text"}]}} />', "takes source: dto.<field>"},
    {"a text argument that is a string", BASE, '<Cell title={{key: "x", args: ["t"]}} />', "a text argument is {format"},
    {"a localized text with an unknown key", BASE, '<Cell title={{key: "x", value: "y"}} />', "a localized text has no key 'value'"},
    {"a localized text with no key", BASE, '<Cell title={{args: [{format: "text", source: dto.t}]}} />', "a localized text needs a key"},
    {"a status footer with a bool argument", BASE, '<Section status={{loading: {key: "x", args: [{format: "text", source: dto.on}]}}}><Cell title="x" /></Section>', "dto.on is bool, expected text"},
}

for _, case in ipairs(positives) do
    local report, failure = run(screen(case[2], case[3]), case[1])
    expect(report ~= nil and #report.errors == 0, "accepted: " .. case[1], failure or table.concat(report and report.errors or {}, "; "))
end

for _, case in ipairs(refusals) do
    local report, failure = run(screen(case[2], case[3]), case[1])
    local messages = report and report.errors or {failure or "the checker raised"}
    expect(contains(messages, case[4]), "refused: " .. case[1], table.concat(messages, "; "))
end

io.write(string.format("uigen spec checker self-test: %d check(s), %d failure(s)\n", checks, failures))
if failures > 0 then
    raise("%s", "uigen spec checker self-test failed")
end

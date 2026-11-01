local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local reader = import("spec.reader", {rootdir = path.join(ROOT, "uigen")})
local checker = import("spec.checker", {rootdir = path.join(ROOT, "uigen")})
local screen = import("generator.screen", {rootdir = path.join(ROOT, "uigen")})
local read = import("uibind.read", {rootdir = ROOT})
local check = import("uibind.check", {rootdir = ROOT})
local emit = import("uibind.emit", {rootdir = ROOT})

local checks, failures = 0, 0
local seam, screen_under_test

local function expect(condition, label, detail)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        io.write("FAIL " .. label .. (detail and (": " .. detail) or "") .. "\n")
    end
end

local function attempt(binding, screen)
    local failure
    try {
        function () check.check_binding(binding, seam, screen, ROOT) end,
        catch {
            function (err) failure = tostring(err or "failed") end
        }
    }
    return failure
end

local function expect_error(mutate, needle, label, screen)
    local binding = read.read_binding(path.join(ROOT, "uibind", "tests", "fixtures", "business_location.bind.ts"))
    mutate(binding)
    local failure = attempt(binding, screen or screen_under_test)
    expect(failure ~= nil and failure:find(needle, 1, true) ~= nil, label, failure or "accepted")
end

local catalog = checker.load_catalog(path.join(ROOT, "uigen", "schema", "catalog.json"))
local spec = path.join(ROOT, "screens", "business", "business_location.tsx")
local module = reader.parse_module(io.readfile(spec), spec)
local report = checker.check_module(module, catalog, spec)
expect(#report.errors == 0, "the business location spec passes the checker", table.concat(report.errors, "; "))
local _, shape = screen.emit_screen(module, report, "BusinessLocation", {fidelity = import("tokens.fidelity", {rootdir = ROOT}).tokens()})
screen_under_test = {stem = "business_location", spec = spec, report = report, shape = shape}
seam = read.read_json(path.join(ROOT, "services", "tdlib.json"))

local extra_content = {}
for name, ctype in pairs(report.content) do
    extra_content[name] = ctype
end
extra_content.unwritten = "text"
local with_unwritten = {
    stem = screen_under_test.stem,
    spec = screen_under_test.spec,
    shape = screen_under_test.shape,
    report = {content = extra_content, item = report.item, bridges = report.bridges, delegates = report.delegates},
}

local fixture = path.join(ROOT, "uibind", "tests", "fixtures", "business_location.bind.ts")
local plan = check.check_binding(read.read_binding(fixture), seam, screen_under_test, ROOT)
expect(#plan.methods == 7, "the plan covers the seven delegate methods of the business location contract", tostring(#plan.methods))
local modes = {}
for _, method in ipairs(plan.methods) do
    modes[method.name] = method.mode
end
expect(modes.loadWithCompletion == "steps", "load is a call with a map", tostring(modes.loadWithCompletion))
expect(modes.saveAddress == "steps", "save is a call with a converter input", tostring(modes.saveAddress))
expect(modes.setAddressText == "assign", "a text change is an assignment", tostring(modes.setAddressText))
expect(modes.clearLocation == "assign", "clearing the location is an assignment", tostring(modes.clearLocation))
expect(modes.pickedLocation == "assign", "a picked location is an assignment", tostring(modes.pickedLocation))
expect(modes.deleteRowShownWithAddressText == "hook", "the delete-row rule is a hook", tostring(modes.deleteRowShownWithAddressText))
expect(plan.session.userId == "int64", "the session user id is declared as int64")

expect_error(function (b) b.methods.setPointOff = nil end, "setPointOff has no binding", "a delegate method without a binding is rejected")
expect_error(function (b) b.methods.bogus = {hook = true} end, "binding names bogus", "a binding for a method the contract does not declare is rejected")
expect_error(function (b) b.methods.loadWithCompletion.steps[1].call = "nope" end, "no operation nope", "an unknown service operation is rejected")
expect_error(function (b) b.methods.loadWithCompletion.map[1] = {from = "full.businessInfo.location", to = {"content.latitude"}} end, "is optional, so it needs a converter", "a path through an optional field needs a converter")
expect_error(function (b) b.methods.loadWithCompletion.map = {} end, "content field unwritten is written by no map or assign", "a content field nothing writes is rejected", with_unwritten)
expect_error(function (b) b.methods.setPointOff.assign = {["content.hasPoint"] = "yes"} end, "value does not fit content.hasPoint", "a literal of the wrong type is rejected")
expect_error(function (b) b.session = {} end, "session.userId is not a declared session value", "a session value needs a declaration")
expect_error(function (b) b.converters.TGBusinessLocationInput.out = {"BusinessLocation", "bool"} end, "must give one BusinessLocation", "a converter with the wrong output count is rejected")
expect_error(function (b) b.converters.TGBusinessLocationInput["in"] = {"string", "double", "double"} end, "declares 4 parameters, the binding needs 3", "a converter whose header disagrees with the binding is rejected")
expect_error(function (b) b.converters.TGUnused = {header = "uibind/tests/fixtures/TGBusinessDerivation.h", ["in"] = {"string"}, out = {"string"}} end, "TGUnused is declared but no binding uses it", "an unused converter is rejected")
expect_error(function (b) b.methods.saveAddress.hook = true end, "exactly one of", "a method with steps and a hook is rejected")

local function expect_has(text, needle, label)
    expect(text ~= nil and text:find(needle, 1, true) ~= nil, label, needle)
end

local config = read.read_json(path.join(ROOT, "uibind.json"))
local files, notes = emit.emit_screen(plan, screen_under_test, seam, config)
local base_h = files["UGBusinessLocationBridgeBase.h"]
local base_m = files["UGBusinessLocationBridgeBase.m"]
expect(base_h ~= nil and base_m ~= nil, "the binding emits a base header and source")
expect_has(base_h, "@interface UGBusinessLocationBridgeBase : NSObject <UGBusinessLocationBridge>", "the base adopts the delegate protocol")
expect_has(base_h, "- (long long)sessionUserId;", "the base declares the session hook")
expect_has(base_m, "[[TGClient shared] sendFunction:[[TDGetUserFullInfo alloc] initWithUserId:[self sessionUserId]]", "load sends the generated sender through the accessor")
expect_has(base_m, "TGBusinessLocationContentFromLocation(full.businessInfo.location, &addressTextMapped, &hasPointMapped, &latitudeMapped, &longitudeMapped);", "load maps the response through the converter")
expect_has(base_m, "strongSelf1.loadFinished = YES;", "load records that it finished")
expect_has(base_m, "- (BOOL)deleteRowShownWithAddressText:(NSString *)addressText hasPoint:(BOOL)hasPoint {", "the derived rule keeps its protocol signature")
expect_has(base_m, "[NSException raise:NSInternalInconsistencyException format:@\"not implemented: %@ %@\"", "an unoverridden hook raises")
expect_has(base_m, "self.content.hasPoint = NO;", "a local change assigns the content field")
expect_has(base_m, "TGBusinessLocationInput(addressText, latitude, longitude, hasPoint)", "save passes the arguments to the input converter")
local _, header_imports = base_m:gsub("TGBusinessDerivation.h", "")
expect(header_imports == 1, "a converter header is imported once", tostring(header_imports))
expect(#notes.hooks == 1 and notes.hooks[1] == "deleteRowShownWithAddressText", "the build note lists the hook methods")

io.write(string.format("uibind self-test: %d checks, %d failures\n", checks, failures))
if failures > 0 then
    raise("uibind self-test failed")
end

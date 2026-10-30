local generate = import("generate", {rootdir = os.scriptdir()})

local function fixture()
    return {
        {name = "TGAlphaDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
            {name = "flag", type = "bool"},
            {name = "text", key = "action", type = "string", optional = true},
            {name = "poll", type = "object", class = "TDPoll", header = "TDPoll.h"},
        }},
        {name = "TGBetaNotification"},
        {name = "UIApplicationDidBecomeActiveNotification", system = true, class = "TGApplicationDidBecomeActive"},
        {name = "MPMovieNotification", unsupported = "not modelled"},
    }
end

local function expect(text, needle, message)
    if not text:find(needle, 1, true) then raise(message .. ": missing " .. needle) end
end

local function count(text, needle)
    local _, n = text:gsub(needle:gsub("%p", "%%%0"), "")
    return n
end

local function expect_problem(entries, declared, needle)
    local _, problems = generate.outputs(entries, declared or {})
    for _, problem in ipairs(problems) do
        if problem:find(needle, 1, true) then return end
    end
    raise("expected a problem containing " .. needle .. "; got: " .. table.concat(problems, " | "))
end

local result, problems = generate.outputs(fixture(), {})
if #problems > 0 then raise("the fixture should generate: " .. table.concat(problems, " | ")) end
local header = result["TGNotificationCatalog.h"]
local source = result["TGNotificationCatalog.m"]

expect(header, "@interface TGAlphaDidChange : NSObject", "a notification becomes a class")
expect(header, "+ (void)postObject:(id)object\n\tchatId:(int64_t)chatId", "a payload post takes typed keywords")
expect(header, "@property (nonatomic, readonly) TDPoll *poll;", "an object field is a typed readonly property")
expect(header, "@property (nonatomic, readonly) NSString *text;", "an optional string is a typed readonly property")
expect(header, "@class TDPoll;", "an object class is forward declared")
expect(header, "@interface TGAlphaDidChangePayload : NSObject", "a payload has its own class")
expect(header, "+ (id<NSObject>)observeObject:(id)object\n\tqueue:(NSOperationQueue *)queue\n\tblock:(void (^)(TGAlphaDidChangePayload *payload))block;",
    "an observer takes an object filter, a queue and a payload block")
expect(header, "+ (id<NSObject>)observe:(void (^)(TGAlphaDidChangePayload *payload))block;", "an observer without a queue is generated")
expect(header, "+ (id<NSObject>)observeOnMainQueue:", "an observer on the main queue is generated")
if count(header, "+ (void)postObject:") ~= 2 then raise("the two posting classes post and the system class does not") end
if header:find("TGMovie", 1, true) then raise("an unsupported name gets no class") end

expect(source, "#import \"TDPoll.h\"", "an object class's header is imported")
expect(source, "static NSString *const TGAlphaDidChangeName = @\"TGAlphaDidChangeNotification\";", "the name constant holds the catalog name")
expect(source, "addObserverForName:UIApplicationDidBecomeActiveNotification", "a system name is observed by the platform's own constant")
if source:find("TGApplicationDidBecomeActiveName", 1, true) then raise("a system name gets no alias constant") end
expect(source, "info[@\"chatId\"] = @(chatId);", "a required scalar is boxed into the payload")
expect(source, "if (text)\n\t\tinfo[@\"action\"] = text;", "an optional field is written only when present")
expect(source, "info[@\"action\"]", "a field posts under its key")
expect(source, "payload->_chatId = [TGCatalogValue(TGAlphaDidChangeName, info, @\"chatId\", NSNumber.class, NO) longLongValue];",
    "a payload field is read through the checked accessor")
expect(source, "payload->_text = TGCatalogValue(TGAlphaDidChangeName, info, @\"action\", NSString.class, YES);",
    "an optional field may be absent")
expect(source, "payload->_poll = TGCatalogValue(TGAlphaDidChangeName, info, @\"poll\", TDPoll.class, NO);",
    "an object field is checked against its class")
expect(source, "[NSException raise:NSInternalInconsistencyException", "a missing or mistyped field is an explicit error")
expect(source, "block([TGAlphaDidChangePayload catalogPayloadFromInfo:note.userInfo]);", "the block receives the checked payload")
expect(source, "return [self observeObject:nil queue:nil block:block];", "observe without a queue delivers on the poster's thread")
expect(source, "return [self observeObject:nil queue:[NSOperationQueue mainQueue] block:block];", "observeOnMainQueue delivers on the main queue")
expect(source, "block();", "a notification without a payload calls its block with no arguments")

expect_problem({{name = "TGGammaNotification", fields = {{name = "n", type = "int64", optional = true}}}}, {}, "only object types can be optional")
expect_problem({{name = "TGGammaNotification", fields = {{name = "n", type = "float128"}}}}, {}, "unknown type float128")
expect_problem({{name = "TGGammaNotification", fields = {{name = "object", type = "int64"}}}}, {}, "not a usable field name")
expect_problem({{name = "TGGammaNotification", fields = {{name = "n", type = "object", class = "TDPoll"}}}}, {}, "needs header")
expect_problem({{name = "TGGammaNotification"}, {name = "TGGammaNotification"}}, {}, "declared twice")
expect_problem({{name = "TGAlphaDidChangeNotification"}}, {TGAlphaDidChange = true}, "already exists in src")
expect_problem({{name = "TGDeltaNotification", unsupported = ""}}, {}, "unsupported needs a reason")
expect_problem({{name = "UIKeyboardWillShowNotification", system = true}}, {}, "must start with TG")
expect_problem({{name = "notAName"}}, {}, "a notification name is an identifier ending in Notification")

print("notification catalog self-test: ok")

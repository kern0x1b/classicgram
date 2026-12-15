local schema = import("lib.tdlib_schema", {rootdir = path.join(os.scriptdir(), "..")})
local model = import("lib.tdlib_model", {rootdir = path.join(os.scriptdir(), "..")})
import("emit", {rootdir = os.scriptdir()})
import("strict", {rootdir = os.scriptdir()})
local pin_module = import("pin", {rootdir = os.scriptdir()})
local contains = import("lib.text", {rootdir = path.join(os.scriptdir(), "..")}).contains

local SNIPPET = [[
double ? = Double;
string ? = String;

int32 = Int32;
int53 = Int53;
int64 = Int64;
bytes = Bytes;

boolFalse = Bool;
boolTrue = Bool;

vector {t:Type} # [ t ] = Vector t;

//@description An error @code Code @message Message
error code:int32 message:string = Error;

//@description Success
ok = Ok;

//@class Shape @description A shape

//@description A circle @radius Radius @new_label Label @id Identifier @tags Tags
shapeCircle radius:double new_label:string id:int64 tags:vector<string> = Shape;

//@description A box @size Size @grid Grid
shapeBox size:int32 grid:vector<vector<int32>> = Shape;

//@description Holder @shape The shape; may be null
holder shape:Shape = Holder;

//@description Flags @can_a A @can_b B
flagRecord can_a:Bool can_b:Bool = FlagRecord;

---functions---

//@description Gets a holder @id Identifier
getHolder id:int53 = Holder;

//@description Sets a holder @id Identifier
setHolder id:int53 = Ok;

//@description Draws a thing. Can be called only by bots
drawBotThing = Ok;

//@description Returns the menu button; for bots only @user_id Identifier of the user
getMenuButton user_id:int53 = Holder;
]]

local function expect(condition, message)
    assert(condition, message)
end

local function method_body(text, signature)
    local start = text:find(signature, 1, true)
    expect(start ~= nil, "the generated source has " .. signature)
    local finish = text:find("\n}", start, true)
    expect(finish ~= nil, "the generated method body is closed")
    return text:sub(start, finish + 2)
end

local function count_of(text, needle)
    local count, from = 0, 1
    while true do
        local hit = text:find(needle, from, true)
        if not hit then
            return count
        end
        count = count + 1
        from = hit + 1
    end
end


function main()
    local parsed = schema.parse(SNIPPET)
    expect(#parsed.classes.Shape == 2, "a class with two constructors must list both")
    expect(parsed.by_name.holder.fields[1].type == "Shape", "a field must keep its TL type")
    local function refused(text, needle)
        local failure
        try {
            function ()
                schema.parse(text)
            end,
            catch {
                function (errors)
                    failure = tostring(errors)
                end
            }
        }
        expect(failure ~= nil and failure:find(needle, 1, true) ~= nil, "a schema line that does not parse must be refused with its file and line: " .. needle)
    end
    refused("holder id:int53 = Holder;\nnot a declaration\n", "td_api.tl:2: not a TL declaration: not a declaration")
    refused("holder id:int53 flag = Holder;\n", "td_api.tl:1: field flag is not name:type")
    expect(#schema.parse("vector {t:Type} # [ t ] = Vector t;\n").constructors == 0, "the built-in vector declaration is declared and skipped")
    expect(parsed.by_name.shapeCircle.description == "A circle", "the description token must be read")
    expect(parsed.class_docs.Shape == "A shape", "the class description must be read")
    expect(#parsed.functions == 4, "all four functions must parse")
    expect(schema.bot_only(parsed.by_name.drawBotThing), "a bots-only description must be recognised")
    expect(schema.bot_only(parsed.by_name.getMenuButton), "the menu button description is bots-only")
    expect(not schema.bot_only(parsed.by_name.getHolder), "an ordinary function must not be flagged")

    expect(model.property_name("chat_id") == "chatId", "snake case must become camel case")
    expect(model.property_name("id") == "identifier", "id must not become a bare id property")
    expect(model.property_name("new_label") == "tdNewLabel", "a new-prefixed name must not follow the ownership convention")
    expect(model.property_name("copy_title") == "tdCopyTitle", "a copy-prefixed name must not follow the ownership convention")
    expect(model.property_name("default") == "defaultValue", "a C keyword must be renamed")
    expect(model.property_name("description") == "descriptionValue", "an NSObject method name must be renamed")
    expect(model.property_name("kind") == "kindValue", "the generated kind property must not be shadowed")
    expect(model.property_name("count") == "countValue", "a count property must not collide with the Foundation count method under an umbrella import")
    expect(model.property_name("newer") == "newer", "a word that merely starts with new must be kept")

    local nested = model.parse_type("vector<vector<int32>>")
    expect(nested.depth == 2 and nested.kind == "Int32", "nested vectors must be measured")
    expect(model.parse_type("chat").kind == "Object", "a constructor type is an object")

    local m = model.build(parsed)
    expect(m.class_class.Shape == "TDShape" and m.abstract.Shape, "a class with several constructors is abstract")
    expect(m.class_class.Holder == "TDHolder" and not m.abstract.Holder, "a class with one constructor is that constructor")
    expect(m.ctor_class.shapeCircle == "TDShapeCircle", "a constructor maps to its own class")
    expect(m.fn_class.getHolder == "TDGetHolder", "a function maps to a request class")

    model.select_roots(m, {})
    expect(#m.functions == 3, "bot-only functions are left out by default")
    local listed = {}
    for _, item in ipairs(m.functions) do
        listed[item.name] = true
    end
    expect(listed.getMenuButton and not listed.drawBotThing, "the user client keeps getMenuButton and nothing else bots-only")
    expect(m.decode.holder and m.decode.shapeCircle and m.decode.shapeBox and m.decode.error, "decoding must reach everything an answer contains")
    expect(table.empty(m.encode),"a request with only scalar parameters encodes no other type")
    local everything = model.build(parsed)
    model.select_roots(everything, {encode_all = true})
    expect(everything.encode.holder and everything.encode.shapeCircle, "encode_all must encode every decodable type")
    expect(contains(emit.implementation(everything, parsed.by_name.holder, false), "- (NSDictionary *)jsonRepresentation {"), "an encodable decoded type must write its JSON representation")

    local circle = parsed.by_name.shapeCircle
    local header_text = emit.header(m, circle, false)
    expect(contains(header_text, "@interface TDShapeCircle : TDShape"), "a variant must subclass its abstract type")
    expect(contains(header_text, "@property (nonatomic, readonly) double radius;"), "a scalar property must be readonly")
    expect(contains(header_text, "@property (nonatomic, readonly) int64_t identifier;"), "id must be exposed as identifier")
    expect(contains(header_text, "@property (nonatomic, readonly, copy) NSArray<NSString *> *tags;"), "a vector must be a typed array")
    local implementation_text = emit.implementation(m, circle, false)
    expect(contains(header_text, "+ (nullable instancetype)objectWithJSON:(nullable id)json error:(TDError * _Nullable * _Nonnull)error;"), "every object declares a strict decoder")
    expect(contains(implementation_text, 'TDStrictValidateVariant(json, @"TDShapeCircle", @"shapeCircle", error)'), "a strict decoder checks its own @type first")
    expect(contains(implementation_text, 'TDStrictValidateField(json, @"id", TDValueKindInt64, 0, Nil, @"TDShapeCircle", error)'), "a strict decoder validates each field with its kind, depth and class")
    expect(contains(implementation_text, 'TDStrictValidateField(json, @"tags", TDValueKindString, 1, Nil, @"TDShapeCircle", error)'), "a strict decoder validates a vector at its depth")
    expect(contains(implementation_text, "return [[self alloc] initWithJSON:json];"), "a strict decoder builds the object only after every field validates")
    expect(contains(header_text, "+ (BOOL)validateJSON:(nullable id)json error:(TDError * _Nullable * _Nonnull)error;"), "every decodable class declares a validator that builds nothing")
    local validation = method_body(implementation_text, "+ (BOOL)validateJSON:(id)json error:(TDError **)error {")
    local construction = method_body(implementation_text, "+ (instancetype)objectWithJSON:(id)json error:(TDError **)error {")
    expect(contains(validation, 'TDStrictValidateVariant(json, @"TDShapeCircle", @"shapeCircle", error)'), "validation checks the variant")
    expect(contains(validation, 'TDStrictValidateField(json, @"radius", TDValueKindDouble, 0, Nil, @"TDShapeCircle", error)'), "validation checks every field")
    expect(not contains(validation, "initWithJSON") and not contains(validation, "objectWithJSON"), "validation never constructs an object")
    expect(count_of(construction, "initWithJSON") == 1 and contains(construction, "[self validateJSON:json error:error]"), "a strict decoder validates once, then constructs once")
    expect(not contains(implementation_text, "+ (instancetype)objectWithJSON:(id)json {"), "the lenient entry point is inherited, not regenerated")
    expect(contains(implementation_text, 'TDReadDouble(json, @"radius")'), "a double must be read with its reader")
    expect(contains(implementation_text, 'TDReadInt64(json, @"id")'), "an int64 must be read from the id key")
    expect(contains(implementation_text, 'TDReadArray(json, @"tags", TDValueKindString, Nil)'), "an array must be read with its element kind")
    expect(contains(implementation_text, "return TDShapeKindShapeCircle;"), "a variant must report its kind")
    expect(not contains(implementation_text, "jsonRepresentation"), "a type that is only decoded must not encode")
    local box_text = emit.implementation(m, parsed.by_name.shapeBox, false)
    expect(contains(box_text, 'TDReadMatrix(json, @"grid", TDValueKindInt32, Nil)'), "a vector of vectors must be read as a matrix")
    local holder_text = emit.header(m, parsed.by_name.holder, false)
    expect(contains(holder_text, "@class TDShape;") and contains(holder_text, "@property (nonatomic, readonly, strong, nullable) TDShape *shape;"), "an object field is a nullable forward-declared property")
    expect(contains(emit.implementation(m, parsed.by_name.holder, false), 'TDStrictValidateField(json, @"shape", TDValueKindObject, 0, [TDShape class], @"TDHolder", error)'), "an object field validates against its class")
    expect(contains(box_text, 'TDStrictValidateField(json, @"grid", TDValueKindInt32, 2, Nil, @"TDShapeBox", error)'), "a vector of vectors validates at depth two")
    local base_text = emit.abstract_header(m, "Shape", {parsed.by_name.shapeBox, parsed.by_name.shapeCircle})
    expect(contains(base_text, "TDShapeKindUnknown = 0,") and contains(base_text, "TDShapeKindShapeBox,"), "an abstract type must list every variant in its kind")
    local base_implementation = emit.abstract_implementation(m, "Shape", {parsed.by_name.shapeCircle, parsed.by_name.shapeBox})
    expect(contains(base_implementation, "TDStrictVariantClass(json, self, error)"), "abstract strict decoding answers an explicit error for an unknown variant")
    expect(contains(method_body(base_implementation, "+ (BOOL)validateJSON:(id)json error:(TDError **)error {"), "[target validateJSON:json error:error]"), "an abstract validator checks the chosen variant without building it")
    expect(contains(method_body(base_implementation, "+ (instancetype)objectWithJSON:(id)json error:(TDError **)error {"), "[[target alloc] initWithJSON:json]"), "an abstract strict decoder validates once, then builds the variant")
    expect(contains(base_implementation, 'TDShapeKind TDShapeKindForTypeName(NSString *typeName) {'), "an abstract type must look its kind up by name")
    expect(contains(base_implementation, 'if (![typeName isKindOfClass:NSString.class])'), "a kind lookup must answer the unknown kind for a value that is not a string, such as a JSON null")
    expect(base_implementation:find('{"shapeBox", TDShapeKindShapeBox},', 1, true) < base_implementation:find('{"shapeCircle", TDShapeKindShapeCircle},', 1, true), "the lookup table must be sorted by byte order for the binary search")
    local registry_text = emit.registry(m, {{"holder", "TDHolder"}})
    expect(contains(registry_text, '{"holder", "TDHolder"}'), "the registry must map a type name to its class")
    expect(contains(strict.strict_header(), "TDStrictValidateField") and contains(strict.strict_header(), "TDStrictVariantClass"), "the strict runtime exposes the generated validators")
    expect(contains(strict.strict_header(), "+ (BOOL)validateJSON:(nullable id)json error:(TDError * _Nullable * _Nonnull)error;"), "the strict runtime declares validation as separate from construction")
    expect(contains(strict.strict_implementation(), "[base validateJSON:value error:&nested]") and not contains(strict.strict_implementation(), "[base objectWithJSON:value error:&nested]"), "nested validation checks a field without constructing its object")
    expect(not contains(strict.strict_implementation(), 'stringWithFormat:@"%@[%lu]"'), "validating an array never formats a path on the success path")
    expect(contains(strict.strict_implementation(), "TDStrictFieldPath field = { key, -1, -1 };"), "an array passes its indices instead of a formatted path")
    expect(contains(strict.strict_implementation(), "kind == TDValueKindObject && (!value || value == NSNull.null)"), "a missing or null object field is absent, as TDLib writes it")
    expect(contains(strict.strict_implementation(), "is missing field"), "a missing field fails the decode, it is never defaulted")
    expect(contains(strict.strict_implementation(), "has no strict decoder"), "a class without a strict decoder answers an explicit error")
    expect(contains(emit.senders_implementation(m), "[self sendFunction:[[TDGetHolder alloc] initWithIdentifier:identifier] typedCompletion:completion];"), "the sender keeps its signature and body")
    expect(not contains(emit.senders_header(m), "Strict") and not contains(emit.senders_implementation(m), "Strict"), "a sender has one family, with no strict copy beside it")
    expect(not contains(strict.strict_implementation(), "TDDeliverStrictAnswer"), "no strict path delivers an answer outside the one answer decoder")
    expect(contains(emit.senders_header(m), "- (void)tdSetHolderOkWithIdentifier:") and contains(emit.senders_header(m), "completion:(nullable void (^)(BOOL ok, TDError *_Nullable error))completion;"), "an ok-answer function gets a BOOL sender that reports its error explicitly")
    expect(not contains(emit.senders_header(m), "tdGetHolderOk"), "an answer that is not ok gets no BOOL sender")
    expect(contains(emit.senders_implementation(m), "[self sendFunction:[[TDSetHolder alloc] initWithIdentifier:identifier] typedCompletion:TDOkCompletion(completion)];"), "the BOOL sender converts the answer with !error and keeps the TDError")
    expect(contains(emit.senders_implementation(m), "static TDAnswerCompletion TDOkCompletion(void (^completion)(BOOL ok, TDError *error)) {"), "the BOOL conversion is a static helper in the senders unit")

    local flag_header = emit.header(m, parsed.by_name.flagRecord, false)
    expect(contains(flag_header, "+ (NSArray<NSString *> *)flagNames;") and contains(flag_header, "- (NSDictionary<NSString *, NSNumber *> *)flagDictionary;"), "a record of only booleans must declare its flag accessors")
    local flag_text = emit.implementation(m, parsed.by_name.flagRecord, false)
    expect(contains(flag_text, '@"can_a",') and contains(flag_text, '@"can_b" : @(_canB),'), "a flag accessor must name each wire field and read its property")
    expect(contains(flag_text, "\t\t\tjson[name] = flags[name];") and contains(flag_text, "return [self decodeJSON:json source:TGDecodeSourceLocal];"), "objectWithFlags must decode its dictionary strictly, so a missing flag is a fault")
    expect(contains(flag_header, "typedef NS_ENUM(NSInteger, TDFlagRecordFlag) {") and contains(flag_header, "- (BOOL)valueOfFlag:(TDFlagRecordFlag)flag;") and contains(flag_header, "- (instancetype)objectBySettingFlag:(TDFlagRecordFlag)flag to:(BOOL)value;"), "a record of only booleans must declare a typed flag enum and typed accessors")
    expect(contains(flag_text, "\t\tcase TDFlagRecordFlagCanB:") and contains(flag_text, "\t\t\treturn _canB;") and contains(flag_text, "\tcopy->_canA = _canA;"), "the typed accessors must switch over the enum and copy every flag")
    expect(not contains(holder_text, "flagDictionary"), "a record with a non-boolean field must not get flag accessors")

    expect(contains(header_text, "- (instancetype)withRadius:(double)radius;"), "every property must declare a copy method that replaces it")
    expect(contains(header_text, "- (instancetype)withIdentifier:(int64_t)identifier;"), "the identifier property must have a copy method named after it")
    expect(contains(header_text, "- (instancetype)withTags:(NSArray<NSString *> *)tags;"), "a vector property must declare its copy method with the typed array")
    expect(contains(implementation_text, "- (instancetype)copyForChange {"), "a copy method must start from a shallow copy of the object")
    expect(contains(implementation_text, "changed->_radius = _radius;"), "the shallow copy must carry each scalar property")
    expect(contains(implementation_text, "- (instancetype)withRadius:(double)radius {\n\tTDShapeCircle *changed = [self copyForChange];\n\tchanged->_radius = radius;\n\treturn changed;\n}"), "a copy method must replace only its own property on the copy")
    expect(contains(implementation_text, "changed->_tags = [tags copy];"), "a copy method must store a vector with the same copy rule as init")
    expect(contains(holder_text, "- (instancetype)withShape:(nullable TDShape *)shape;"), "an object property must declare a nullable copy method")
    local holder_implementation = emit.implementation(m, parsed.by_name.holder, false)
    expect(contains(holder_implementation, "changed->_shape = shape;"), "an object property must be stored strongly on the copy")
    expect(contains(flag_header, "- (instancetype)withCanA:(BOOL)canA;"), "a flag property must declare a copy method with a bool parameter")
    expect(not contains(emit.header(m, parsed.by_name.holder, false), "copyForChange"), "the shallow copy must not appear in the public header")
    expect(emit.umbrella({"TDHolder.h", "TDShape.h"}) == '#import "TDHolder.h"\n#import "TDShape.h"\n', "the umbrella must import each header in the order given")

    local commit = string.rep("a", 40)
    local project = import("tools.build.project_text", {rootdir = path.join(os.scriptdir(), "..", "..")})
    local files = {["xmake.lua"] = 'includes("xmake/packages.lua")\n', ["xmake/packages.lua"] = 'package("tdlib")\n    add_versions("1.8.71", "' .. commit .. '")\npackage_end()\n'}
    local text = project.collect("xmake.lua", function (file) return files[file] end, function (file) return files[file] ~= nil end)
    expect(pin_module.built_commit(text) == commit, "the tdlib package is found in a file xmake.lua includes")
    expect(pin_module.built_commit(files["xmake.lua"]) == nil, "without the include the package is not found")

    print("tdlib generator self-test passed")
end

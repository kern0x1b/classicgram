local model = import("lib.tdlib_model", {rootdir = path.join(os.scriptdir(), "..")})
local byte_less = import("lib.text", {rootdir = path.join(os.scriptdir(), "..")}).byte_less

local SCALAR = {Int32 = "int32_t", Int53 = "int64_t", Int64 = "int64_t", Double = "double", Bool = "BOOL"}
local BOXED = {Int32 = "NSNumber *", Int53 = "NSNumber *", Int64 = "NSNumber *", Double = "NSNumber *", Bool = "NSNumber *", String = "NSString *", Bytes = "NSData *"}

local function field_model(m, field)
    local info = model.parse_type(field.type)
    local result = {
        name = model.property_name(field.name),
        json = field.name,
        depth = info.depth,
        kind = info.kind,
        pointer = false
    }
    if info.kind == "Object" then
        result.class = model.element_class(m, info.element)
        assert(result.class, "no class for " .. info.element .. " in field " .. field.name)
    end
    local element_type
    if info.kind == "Object" then
        element_type = result.class .. " *"
    else
        element_type = BOXED[info.kind]
    end
    if info.depth == 0 then
        if info.kind == "Object" then
            result.type = element_type
            result.pointer = true
            result.nullable = true
            result.attributes = "nonatomic, readonly, strong, nullable"
        elseif info.kind == "String" or info.kind == "Bytes" then
            result.type = element_type
            result.pointer = true
            result.attributes = "nonatomic, readonly, copy"
        else
            result.type = SCALAR[info.kind]
            result.attributes = "nonatomic, readonly"
        end
    elseif info.depth == 1 then
        result.type = "NSArray<" .. element_type .. "> *"
        result.pointer = true
        result.attributes = "nonatomic, readonly, copy"
    elseif info.depth == 2 then
        result.type = "NSArray<NSArray<" .. element_type .. "> *> *"
        result.pointer = true
        result.attributes = "nonatomic, readonly, copy"
    else
        error("vector nesting deeper than two in field " .. field.name)
    end
    return result
end

local function declaration(field)
    local spacer = field.pointer and "" or " "
    return string.format("@property (%s) %s%s%s;", field.attributes, field.type, spacer, field.name)
end

local function strict_declaration()
    return "+ (nullable instancetype)objectWithJSON:(nullable id)json error:(TDError * _Nullable * _Nonnull)error;"
end

local function validate_declaration()
    return "+ (BOOL)validateJSON:(nullable id)json error:(TDError * _Nullable * _Nonnull)error;"
end

local function value_kind(field)
    return "TDValueKind" .. field.kind
end

local function class_argument(field)
    if field.class then
        return "[" .. field.class .. " class]"
    end
    return "Nil"
end

local function strict_field_statement(field, objc)
    return string.format('\tif (!TDStrictValidateField(json, @"%s", %s, %d, %s, @"%s", error)) return NO;', field.json, value_kind(field), field.depth, class_argument(field), objc)
end

local function strict_variant_statement(objc, item)
    return string.format('\tif (!TDStrictValidateVariant(json, @"%s", @"%s", error)) return NO;', objc, item.name)
end

local function read_expression(field)
    if field.depth == 0 then
        if field.kind == "Int32" then
            return string.format('TDReadInt32(json, @"%s")', field.json)
        elseif field.kind == "Int53" or field.kind == "Int64" then
            return string.format('TDReadInt64(json, @"%s")', field.json)
        elseif field.kind == "Object" then
            return string.format('TDReadObject(json, @"%s", [%s class])', field.json, field.class)
        else
            return string.format('TDRead%s(json, @"%s")', field.kind, field.json)
        end
    end
    local reader = field.depth == 1 and "TDReadArray" or "TDReadMatrix"
    return string.format('%s(json, @"%s", %s, %s)', reader, field.json, value_kind(field), class_argument(field))
end

local function write_statement(field)
    local ivar = "_" .. field.name
    if field.depth == 0 then
        if field.kind == "Object" then
            return string.format('TDWriteObject(json, @"%s", %s);', field.json, ivar)
        end
        return string.format('TDWrite%s(json, @"%s", %s);', field.kind, field.json, ivar)
    end
    local writer = field.depth == 1 and "TDWriteArray" or "TDWriteMatrix"
    return string.format('%s(json, @"%s", %s, %s);', writer, field.json, value_kind(field), ivar)
end

local function parameter_list(fields)
    local parts = {}
    for index, field in ipairs(fields) do
        local label = index == 1 and ("initWith" .. model.capitalize(field.name)) or field.name
        local nullability = field.nullable and "nullable " or ""
        table.insert(parts, string.format("%s:(%s%s)%s", label, nullability, field.type, field.name))
    end
    return table.concat(parts, " ")
end

local function init_signature(fields)
    if #fields == 0 then
        return nil
    end
    return "- (instancetype)" .. parameter_list(fields)
end

local function assignment(field, owner)
    local ivar = (owner or "") .. "_" .. field.name
    if field.kind == "Object" and field.depth == 0 then
        return string.format("%s = %s;", ivar, field.name)
    end
    if field.pointer then
        return string.format("%s = [%s copy];", ivar, field.name)
    end
    return string.format("%s = %s;", ivar, field.name)
end

local function with_selector(field)
    return "with" .. model.capitalize(field.name)
end

local function with_declaration(field)
    local nullability = field.nullable and "nullable " or ""
    return string.format("- (instancetype)%s:(%s%s)%s;", with_selector(field), nullability, field.type, field.name)
end

local function append_with_methods(lines, objc, fields)
    table.insert(lines, "- (instancetype)copyForChange {")
    table.insert(lines, string.format("\t%s *changed = [[%s alloc] init];", objc, objc))
    for _, field in ipairs(fields) do
        table.insert(lines, string.format("\tchanged->_%s = _%s;", field.name, field.name))
    end
    table.insert(lines, "\treturn changed;")
    table.insert(lines, "}")
    table.insert(lines, "")
    for _, field in ipairs(fields) do
        local nullability = field.nullable and "nullable " or ""
        table.insert(lines, string.format("- (instancetype)%s:(%s%s)%s {", with_selector(field), nullability, field.type, field.name))
        table.insert(lines, string.format("\t%s *changed = [self copyForChange];", objc))
        table.insert(lines, "\t" .. assignment(field, "changed->"))
        table.insert(lines, "\treturn changed;")
        table.insert(lines, "}")
        table.insert(lines, "")
    end
end

local function forward_declarations(fields, own)
    local seen, list = {}, {}
    for _, field in ipairs(fields) do
        if field.class and field.class ~= own and not seen[field.class] then
            seen[field.class] = true
            table.insert(list, field.class)
        end
    end
    table.sort(list)
    return list
end

local function enum_member(base_name, item)
    return base_name .. "Kind" .. model.capitalize(item.name)
end

function abstract_header(m, class_name, members)
    local objc = m.class_class[class_name]
    local lines = {"#import <Foundation/Foundation.h>", '#import "TDObject.h"', '#import "TDStrictDecode.h"', "", "NS_ASSUME_NONNULL_BEGIN", ""}
    table.insert(lines, string.format("typedef NS_ENUM(NSInteger, %sKind) {", objc))
    table.insert(lines, string.format("\t%sKindUnknown = 0,", objc))
    for index, item in ipairs(members) do
        table.insert(lines, string.format("\t%s%s", enum_member(objc, item), index < #members and "," or ""))
    end
    table.insert(lines, "};")
    table.insert(lines, "")
    table.insert(lines, string.format("@interface %s : TDObject", objc))
    table.insert(lines, strict_declaration())
    table.insert(lines, validate_declaration())
    table.insert(lines, "")
    table.insert(lines, string.format("@property (nonatomic, readonly) %sKind kind;", objc))
    table.insert(lines, "")
    table.insert(lines, "@end")
    table.insert(lines, "")
    table.insert(lines, "#ifdef __cplusplus")
    table.insert(lines, 'extern "C" {')
    table.insert(lines, "#endif")
    table.insert(lines, "")
    table.insert(lines, string.format("%sKind %sKindForTypeName(NSString * _Nullable typeName);", objc, objc))
    table.insert(lines, "")
    table.insert(lines, "#ifdef __cplusplus")
    table.insert(lines, "}")
    table.insert(lines, "#endif")
    table.insert(lines, "")
    table.insert(lines, "NS_ASSUME_NONNULL_END")
    return table.concat(lines, "\n") .. "\n"
end

function abstract_implementation(m, class_name, members)
    local objc = m.class_class[class_name]
    local sorted = {}
    for _, item in ipairs(members) do
        table.insert(sorted, item)
    end
    table.sort(sorted, function(a, b)
        return byte_less(a.name, b.name)
    end)
    local entry = objc .. "KindEntry"
    local lines = {
        "typedef struct {",
        "\tconst char *name;",
        string.format("\t%sKind kind;", objc),
        string.format("} %s;", entry),
        "",
        string.format("static const %s %sKindTable[] = {", entry, objc)
    }
    for _, item in ipairs(sorted) do
        table.insert(lines, string.format('\t{"%s", %s},', item.name, enum_member(objc, item)))
    end
    table.insert(lines, "};")
    table.insert(lines, "")
    table.insert(lines, string.format("static int %sKindCompare(const void *key, const void *element) {", objc))
    table.insert(lines, string.format("\treturn strcmp(key, ((const %s *)element)->name);", entry))
    table.insert(lines, "}")
    table.insert(lines, "")
    table.insert(lines, string.format("%sKind %sKindForTypeName(NSString *typeName) {", objc, objc))
    table.insert(lines, "\tif (![typeName isKindOfClass:NSString.class])")
    table.insert(lines, string.format("\t\treturn %sKindUnknown;", objc))
    table.insert(lines, "\tconst char *name = typeName.UTF8String;")
    table.insert(lines, "\tif (!name || strlen(name) != typeName.length)")
    table.insert(lines, string.format("\t\treturn %sKindUnknown;", objc))
    table.insert(lines, string.format("\tconst %s *hit = bsearch(name, %sKindTable, sizeof(%sKindTable) / sizeof(%sKindTable[0]), sizeof(%sKindTable[0]), %sKindCompare);", entry, objc, objc, objc, objc, objc))
    table.insert(lines, string.format("\treturn hit ? hit->kind : %sKindUnknown;", objc))
    table.insert(lines, "}")
    table.insert(lines, "")
    for _, line in ipairs({
        string.format("@implementation %s", objc),
        "",
        "+ (BOOL)validateJSON:(id)json error:(TDError **)error {",
        "\tClass target = TDStrictVariantClass(json, self, error);",
        "\treturn target ? [target validateJSON:json error:error] : NO;",
        "}",
        "",
        "+ (instancetype)objectWithJSON:(id)json error:(TDError **)error {",
        "\tClass target = TDStrictVariantClass(json, self, error);",
        "\tif (!target || ![target validateJSON:json error:error])",
        "\t\treturn nil;",
        "\treturn [[target alloc] initWithJSON:json];",
        "}",
        "",
        "+ (BOOL)isAbstract {",
        string.format("\treturn self == [%s class];", objc),
        "}",
        "",
        string.format("- (%sKind)kind {", objc),
        string.format("\treturn %sKindUnknown;", objc),
        "}",
        "",
        "@end",
        ""
    }) do
        table.insert(lines, line)
    end
    return table.concat(lines, "\n")
end

local function object_fields(m, item)
    local fields = {}
    for _, field in ipairs(item.fields) do
        table.insert(fields, field_model(m, field))
    end
    return fields
end

local function is_flag_record(fields)
    if #fields == 0 then
        return false
    end
    for _, field in ipairs(fields) do
        if field.kind ~= "Bool" or field.depth ~= 0 then
            return false
        end
    end
    return true
end

local function flag_enum(objc)
    return objc .. "Flag"
end

local function flag_member(objc, field)
    return objc .. "Flag" .. model.capitalize(field.name)
end

function header(m, item, is_function)
    local objc = is_function and m.fn_class[item.name] or m.ctor_class[item.name]
    local fields = object_fields(m, item)
    local super, super_import
    if is_function then
        super, super_import = "TDFunction", "TDObject"
    elseif m.abstract[item.result] then
        super = m.class_class[item.result]
        super_import = super
    else
        super, super_import = "TDObject", "TDObject"
    end
    local lines = {"#import <Foundation/Foundation.h>", string.format('#import "%s.h"', super_import), '#import "TDStrictDecode.h"', ""}
    local forwards = forward_declarations(fields, objc)
    for _, name in ipairs(forwards) do
        table.insert(lines, "@class " .. name .. ";")
    end
    if #forwards > 0 then
        table.insert(lines, "")
    end
    table.insert(lines, "NS_ASSUME_NONNULL_BEGIN")
    table.insert(lines, "")
    if not is_function and is_flag_record(fields) then
        table.insert(lines, string.format("typedef NS_ENUM(NSInteger, %s) {", flag_enum(objc)))
        for _, field in ipairs(fields) do
            table.insert(lines, "\t" .. flag_member(objc, field) .. ",")
        end
        table.insert(lines, "\t" .. flag_enum(objc) .. "Count")
        table.insert(lines, "};")
        table.insert(lines, "")
    end
    table.insert(lines, string.format("@interface %s : %s", objc, super))
    table.insert(lines, "+ (NSString *)tdTypeName;")
    if not is_function and m.decode[item.name] then
        table.insert(lines, strict_declaration())
        table.insert(lines, validate_declaration())
    end
    table.insert(lines, "")
    for _, field in ipairs(fields) do
        table.insert(lines, declaration(field))
    end
    if #fields > 0 then
        table.insert(lines, "")
    end
    local signature = init_signature(fields)
    local encodes = is_function or m.encode[item.name]
    if encodes and signature then
        table.insert(lines, signature .. ";")
        table.insert(lines, "")
    end
    for _, field in ipairs(fields) do
        table.insert(lines, with_declaration(field))
    end
    if #fields > 0 then
        table.insert(lines, "")
    end
    if not is_function and is_flag_record(fields) then
        table.insert(lines, "+ (NSArray<NSString *> *)flagNames;")
        table.insert(lines, "+ (instancetype)objectWithFlags:(NSDictionary *)flags;")
        table.insert(lines, "- (NSDictionary<NSString *, NSNumber *> *)flagDictionary;")
        table.insert(lines, string.format("+ (NSString *)nameOfFlag:(%s)flag;", flag_enum(objc)))
        table.insert(lines, string.format("- (BOOL)valueOfFlag:(%s)flag;", flag_enum(objc)))
        table.insert(lines, string.format("- (instancetype)objectBySettingFlag:(%s)flag to:(BOOL)value;", flag_enum(objc)))
        table.insert(lines, "")
    end
    table.insert(lines, "@end")
    table.insert(lines, "")
    table.insert(lines, "NS_ASSUME_NONNULL_END")
    return table.concat(lines, "\n") .. "\n", fields
end

function implementation(m, item, is_function)
    local objc = is_function and m.fn_class[item.name] or m.ctor_class[item.name]
    local fields = object_fields(m, item)
    local lines = {string.format("@implementation %s", objc), ""}
    table.insert(lines, "+ (NSString *)tdTypeName {")
    table.insert(lines, string.format('\treturn @"%s";', item.name))
    table.insert(lines, "}")
    table.insert(lines, "")
    if not is_function and m.abstract[item.result] then
        local base = m.class_class[item.result]
        table.insert(lines, string.format("- (%sKind)kind {", base))
        table.insert(lines, string.format("\treturn %s;", enum_member(base, item)))
        table.insert(lines, "}")
        table.insert(lines, "")
    end
    if is_function then
        table.insert(lines, "+ (Class)resultClass {")
        table.insert(lines, string.format("\treturn [%s class];", model.element_class(m, model.parse_type(item.result).element)))
        table.insert(lines, "}")
        table.insert(lines, "")
    end
    if not is_function and m.decode[item.name] then
        table.insert(lines, "+ (BOOL)validateJSON:(id)json error:(TDError **)error {")
        table.insert(lines, strict_variant_statement(objc, item))
        for _, field in ipairs(fields) do
            table.insert(lines, strict_field_statement(field, objc))
        end
        table.insert(lines, "\treturn YES;")
        table.insert(lines, "}")
        table.insert(lines, "")
        table.insert(lines, "+ (instancetype)objectWithJSON:(id)json error:(TDError **)error {")
        table.insert(lines, "\tif (![self validateJSON:json error:error])")
        table.insert(lines, "\t\treturn nil;")
        table.insert(lines, "\treturn [[self alloc] initWithJSON:json];")
        table.insert(lines, "}")
        table.insert(lines, "")
        table.insert(lines, "- (instancetype)initWithJSON:(NSDictionary *)json {")
        table.insert(lines, "\tself = [super initWithJSON:json];")
        if #fields > 0 then
            table.insert(lines, "\tif (self) {")
            for _, field in ipairs(fields) do
                table.insert(lines, string.format("\t\t_%s = %s;", field.name, read_expression(field)))
            end
            table.insert(lines, "\t}")
        end
        table.insert(lines, "\treturn self;")
        table.insert(lines, "}")
        table.insert(lines, "")
    end
    if is_function or m.encode[item.name] then
        local signature = init_signature(fields)
        if signature then
            table.insert(lines, signature .. " {")
            table.insert(lines, "\tself = [super init];")
            table.insert(lines, "\tif (self) {")
            for _, field in ipairs(fields) do
                table.insert(lines, "\t\t" .. assignment(field))
            end
            table.insert(lines, "\t}")
            table.insert(lines, "\treturn self;")
            table.insert(lines, "}")
            table.insert(lines, "")
        end
        table.insert(lines, "- (NSDictionary *)jsonRepresentation {")
        table.insert(lines, string.format('\tNSMutableDictionary *json = [NSMutableDictionary dictionaryWithCapacity:%d];', #fields + 1))
        table.insert(lines, string.format('\tjson[@"@type"] = @"%s";', item.name))
        for _, field in ipairs(fields) do
            table.insert(lines, "\t" .. write_statement(field))
        end
        table.insert(lines, "\treturn json;")
        table.insert(lines, "}")
        table.insert(lines, "")
    end
    if #fields > 0 then
        append_with_methods(lines, objc, fields)
    end
    if not is_function and is_flag_record(fields) then
        table.insert(lines, "+ (NSArray<NSString *> *)flagNames {")
        table.insert(lines, "\treturn @[")
        for _, field in ipairs(fields) do
            table.insert(lines, string.format('\t\t@"%s",', field.json))
        end
        table.insert(lines, "\t];")
        table.insert(lines, "}")
        table.insert(lines, "")
        table.insert(lines, "+ (instancetype)objectWithFlags:(NSDictionary *)flags {")
        table.insert(lines, string.format('\tNSMutableDictionary *json = [NSMutableDictionary dictionaryWithCapacity:%d];', #fields + 1))
        table.insert(lines, string.format('\tjson[@"@type"] = @"%s";', item.name))
        table.insert(lines, "\tfor (NSString *name in [self flagNames])")
        table.insert(lines, "\t\tif (flags[name])")
        table.insert(lines, "\t\t\tjson[name] = flags[name];")
        table.insert(lines, "\treturn [self decodeJSON:json source:TGDecodeSourceLocal];")
        table.insert(lines, "}")
        table.insert(lines, "")
        table.insert(lines, "- (NSDictionary<NSString *, NSNumber *> *)flagDictionary {")
        table.insert(lines, "\treturn @{")
        for _, field in ipairs(fields) do
            table.insert(lines, string.format('\t\t@"%s" : @(_%s),', field.json, field.name))
        end
        table.insert(lines, "\t};")
        table.insert(lines, "}")
        table.insert(lines, "")
        table.insert(lines, "+ (NSString *)nameOfFlag:(" .. flag_enum(objc) .. ")flag {")
        table.insert(lines, "\tswitch (flag) {")
        for _, field in ipairs(fields) do
            table.insert(lines, string.format("\t\tcase %s:", flag_member(objc, field)))
            table.insert(lines, string.format('\t\t\treturn @"%s";', field.json))
        end
        table.insert(lines, "\t\tcase " .. flag_enum(objc) .. "Count:")
        table.insert(lines, "\t\t\tbreak;")
        table.insert(lines, "\t}")
        table.insert(lines, "\treturn nil;")
        table.insert(lines, "}")
        table.insert(lines, "")
        table.insert(lines, "- (BOOL)valueOfFlag:(" .. flag_enum(objc) .. ")flag {")
        table.insert(lines, "\tswitch (flag) {")
        for _, field in ipairs(fields) do
            table.insert(lines, string.format("\t\tcase %s:", flag_member(objc, field)))
            table.insert(lines, string.format("\t\t\treturn _%s;", field.name))
        end
        table.insert(lines, "\t\tcase " .. flag_enum(objc) .. "Count:")
        table.insert(lines, "\t\t\tbreak;")
        table.insert(lines, "\t}")
        table.insert(lines, "\treturn NO;")
        table.insert(lines, "}")
        table.insert(lines, "")
        table.insert(lines, "- (instancetype)objectBySettingFlag:(" .. flag_enum(objc) .. ")flag to:(BOOL)value {")
        table.insert(lines, string.format("\t%s *copy = [[%s alloc] init];", objc, objc))
        for _, field in ipairs(fields) do
            table.insert(lines, string.format("\tcopy->_%s = _%s;", field.name, field.name))
        end
        table.insert(lines, "\tswitch (flag) {")
        for _, field in ipairs(fields) do
            table.insert(lines, string.format("\t\tcase %s:", flag_member(objc, field)))
            table.insert(lines, string.format("\t\t\tcopy->_%s = value;", field.name))
            table.insert(lines, "\t\t\tbreak;")
        end
        table.insert(lines, "\t\tcase " .. flag_enum(objc) .. "Count:")
        table.insert(lines, "\t\t\tbreak;")
        table.insert(lines, "\t}")
        table.insert(lines, "\treturn copy;")
        table.insert(lines, "}")
        table.insert(lines, "")
    end
    table.insert(lines, "@end")
    table.insert(lines, "")
    return table.concat(lines, "\n"), fields
end

function registry(m, names)
    local lines = {'#import "TDRegistry.h"', "#import <objc/runtime.h>", ""}
    table.insert(lines, "static const char *const TDTypeTable[][2] = {")
    local sorted = {}
    for _, pair in ipairs(names) do
        table.insert(sorted, pair)
    end
    table.sort(sorted, function(a, b)
        return byte_less(a[1], b[1])
    end)
    for _, pair in ipairs(sorted) do
        table.insert(lines, string.format('\t{"%s", "%s"},', pair[1], pair[2]))
    end
    table.insert(lines, "};")
    table.insert(lines, "")
    table.insert(lines, "static int TDTypeCompare(const void *key, const void *element) {")
    table.insert(lines, "\treturn strcmp(key, ((const char *const *)element)[0]);")
    table.insert(lines, "}")
    table.insert(lines, "")
    table.insert(lines, "Class TDClassForTypeName(NSString *typeName) {")
    table.insert(lines, "\tconst char *name = typeName.UTF8String;")
    table.insert(lines, "\tif (!name || strlen(name) != typeName.length)")
    table.insert(lines, "\t\treturn Nil;")
    table.insert(lines, "\tconst char *const *hit = bsearch(name, TDTypeTable, sizeof(TDTypeTable) / sizeof(TDTypeTable[0]), sizeof(TDTypeTable[0]), TDTypeCompare);")
    table.insert(lines, "\treturn hit ? objc_getClass(hit[1]) : Nil;")
    table.insert(lines, "}")
    table.insert(lines, "")
    table.insert(lines, "NSArray<NSString *> *TDAllTypeNames(void) {")
    table.insert(lines, "\tsize_t count = sizeof(TDTypeTable) / sizeof(TDTypeTable[0]);")
    table.insert(lines, "\tNSMutableArray *names = [NSMutableArray arrayWithCapacity:count];")
    table.insert(lines, "\tfor (size_t index = 0; index < count; index++)")
    table.insert(lines, "\t\t[names addObject:@(TDTypeTable[index][0])];")
    table.insert(lines, "\treturn names;")
    table.insert(lines, "}")
    return table.concat(lines, "\n") .. "\n"
end

function umbrella(names)
    local lines = {}
    for _, name in ipairs(names) do
        table.insert(lines, string.format('#import "%s"', name))
    end
    return table.concat(lines, "\n") .. "\n"
end

local function sender_base(objc, suffix)
    return "td" .. objc:sub(3) .. (suffix or "")
end

local function sender_ok_completion()
    return "(nullable void (^)(BOOL ok, TDError *_Nullable error))completion"
end

local function sender_completion(result)
    return string.format("(nullable void (^)(%s *_Nullable result, TDError *_Nullable error))completion", result)
end

local function sender_result(m, item)
    return model.element_class(m, model.parse_type(item.result).element)
end

local function sender_signature(objc, fields, result, suffix)
    local base = sender_base(objc, suffix)
    local completion = suffix == "Ok" and sender_ok_completion() or sender_completion(result)
    if #fields == 0 then
        return string.format("- (void)%sWithCompletion:%s", base, completion)
    end
    local parts = {}
    for index, field in ipairs(fields) do
        local label = index == 1 and (base .. "With" .. model.capitalize(field.name)) or field.name
        local nullability = field.nullable and "nullable " or ""
        table.insert(parts, string.format("%s:(%s%s)%s", label, nullability, field.type, field.name))
    end
    table.insert(parts, "completion:" .. completion)
    return "- (void)" .. table.concat(parts, " ")
end

local function sender_construction(objc, fields)
    if #fields == 0 then
        return string.format("[[%s alloc] init]", objc)
    end
    local parts = {}
    for index, field in ipairs(fields) do
        local label = index == 1 and ("initWith" .. model.capitalize(field.name)) or field.name
        table.insert(parts, string.format("%s:%s", label, field.name))
    end
    return string.format("[[%s alloc] %s]", objc, table.concat(parts, " "))
end

function senders_header(m)
    local lines = {"#import <Foundation/Foundation.h>", "", "@class TGClient;", "@class TDError;"}
    local classes, seen = {}, {TGClient = true, TDError = true}
    local signatures = {}
    for _, item in ipairs(m.functions) do
        local objc = m.fn_class[item.name]
        local fields = object_fields(m, item)
        local result = sender_result(m, item)
        for _, name in ipairs(forward_declarations(fields, objc)) do
            if not seen[name] then
                seen[name] = true
                table.insert(classes, name)
            end
        end
        if not seen[result] then
            seen[result] = true
            table.insert(classes, result)
        end
        table.insert(signatures, sender_signature(objc, fields, result) .. ";")
        if result == "TDOk" then
            table.insert(signatures, sender_signature(objc, fields, result, "Ok") .. ";")
        end
    end
    table.sort(classes)
    for _, name in ipairs(classes) do
        table.insert(lines, "@class " .. name .. ";")
    end
    table.insert(lines, "")
    table.insert(lines, "NS_ASSUME_NONNULL_BEGIN")
    table.insert(lines, "")
    table.insert(lines, "@interface TGClient (TDSenders)")
    table.insert(lines, "")
    for _, signature in ipairs(signatures) do
        table.insert(lines, signature)
    end
    table.insert(lines, "")
    table.insert(lines, "@end")
    table.insert(lines, "")
    table.insert(lines, "NS_ASSUME_NONNULL_END")
    return table.concat(lines, "\n") .. "\n"
end

function senders_implementation(m)
    local lines = {'#import "TGClient.h"', '#import "TGClient+TDSenders.h"', '#import "TGClient+TypedAnswer.h"', '#import "TDLib.h"', "", "static TDAnswerCompletion TDOkCompletion(void (^completion)(BOOL ok, TDError *error)) {", "\tif (!completion)", "\t\treturn nil;", "\treturn ^(id result, TDError *error) {", "\t\tcompletion(!error, error);", "\t};", "}", "", "@implementation TGClient (TDSenders)", ""}
    for _, item in ipairs(m.functions) do
        local objc = m.fn_class[item.name]
        local fields = object_fields(m, item)
        local result = sender_result(m, item)
        table.insert(lines, sender_signature(objc, fields, result) .. " {")
        table.insert(lines, string.format("\t[self sendFunction:%s typedCompletion:completion];", sender_construction(objc, fields)))
        table.insert(lines, "}")
        table.insert(lines, "")
        if result == "TDOk" then
            table.insert(lines, sender_signature(objc, fields, result, "Ok") .. " {")
            table.insert(lines, string.format("\t[self sendFunction:%s typedCompletion:TDOkCompletion(completion)];", sender_construction(objc, fields)))
            table.insert(lines, "}")
            table.insert(lines, "")
        end
    end
    table.insert(lines, "@end")
    return table.concat(lines, "\n") .. "\n"
end

function referenced_headers(fields, own)
    local seen, list = {}, {}
    for _, field in ipairs(fields) do
        if field.class and field.class ~= own and not seen[field.class] then
            seen[field.class] = true
            table.insert(list, field.class)
        end
    end
    table.sort(list)
    return list
end

function type_name_header()
    local lines = {'#import "TDRuntime.h"', "", "NS_ASSUME_NONNULL_BEGIN", "", "@interface TDObject (TypeName)", "",
        "+ (nullable instancetype)objectWithTypeName:(nullable NSString *)typeName;", "", "@end", "", "NS_ASSUME_NONNULL_END", ""}
    return table.concat(lines, "\n")
end

function type_name_implementation()
    local lines = {'#import "TDObject+TypeName.h"', "", "@implementation TDObject (TypeName)", "",
        "+ (nullable instancetype)objectWithTypeName:(nullable NSString *)typeName {",
        "\tif (![typeName isKindOfClass:NSString.class])", "\t\treturn nil;",
        '\treturn [self objectWithJSON:@{@"@type" : typeName}];', "}", "", "@end", ""}
    return table.concat(lines, "\n")
end

local function fixture_zero(field)
    if field.depth > 0 then
        return "@[]"
    end
    if field.kind == "Object" then
        return "[NSNull null]"
    elseif field.kind == "Int64" then
        return '@"0"'
    elseif field.kind == "String" or field.kind == "Bytes" then
        return '@""'
    elseif field.kind == "Bool" then
        return "@NO"
    end
    return "@0"
end

function fixtures_header()
    local lines = {"#import <Foundation/Foundation.h>", "", "NS_ASSUME_NONNULL_BEGIN", "",
        "/// The JSON for one constructor: every field of its schema, with the zero value TDLib writes for an absent field,",
        "/// then the overrides on top. An object field stays absent unless an override sets it, and an override that is not",
        "/// a schema field raises.",
        "NSDictionary *TDFixtureJSON(NSString *typeName, NSDictionary *overrides);", "", "NS_ASSUME_NONNULL_END", ""}
    return table.concat(lines, "\n")
end

function fixtures_implementation(m)
    local items = {}
    for _, item in ipairs(m.parsed.constructors) do
        table.insert(items, item)
    end
    table.sort(items, function(a, b)
        return a.name < b.name
    end)
    local lines = {'#import "TDFixtures.h"', "", "static NSDictionary *TDFixtureSkeletons(void) {",
        "\tstatic NSDictionary *skeletons;", "\tstatic dispatch_once_t once;", "\tdispatch_once(&once, ^{", "\t\tskeletons = @{"}
    for _, item in ipairs(items) do
        local fields = object_fields(m, item)
        if #fields == 0 then
            table.insert(lines, string.format('\t\t\t@"%s" : @{},', item.name))
        else
            table.insert(lines, string.format('\t\t\t@"%s" : @{', item.name))
            for _, field in ipairs(fields) do
                table.insert(lines, string.format('\t\t\t\t@"%s" : %s,', field.json, fixture_zero(field)))
            end
            table.insert(lines, "\t\t\t},")
        end
    end
    local tail = {"\t\t};", "\t});", "\treturn skeletons;", "}", "",
        "NSDictionary *TDFixtureJSON(NSString *typeName, NSDictionary *overrides) {",
        "\tNSDictionary *skeleton = TDFixtureSkeletons()[typeName];",
        "\tif (!skeleton)",
        '\t\t[NSException raise:NSInvalidArgumentException format:@"TDFixtureJSON: no constructor %@", typeName];',
        "\tNSMutableDictionary *json = [skeleton mutableCopy];",
        "\t[json removeObjectsForKeys:[json allKeysForObject:NSNull.null]];",
        '\tjson[@"@type"] = typeName;',
        "\tfor (NSString *key in overrides) {",
        "\t\tif (!skeleton[key])",
        '\t\t\t[NSException raise:NSInvalidArgumentException format:@"TDFixtureJSON: %@ has no field %@", typeName, key];',
        "\t\tjson[key] = overrides[key];",
        "\t}",
        "\treturn json;",
        "}", ""}
    for _, line in ipairs(tail) do
        table.insert(lines, line)
    end
    return table.concat(lines, "\n")
end

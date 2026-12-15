import("tree", {rootdir = os.scriptdir()})
import("facade", {rootdir = path.join(os.scriptdir(), "..", "services")})
import("generate", {rootdir = path.join(os.scriptdir(), "..", "services")})

local CLIENT = [==[
#import "TGClient.h"

@interface TGClient (Fixture)

- (void)statusForUser:(int64_t)userId
		   completion:(void (^ _Nullable)(NSString *status, TDError *_Nullable error))completion;

- (int64_t)savedMessagesChatId;

+ (NSNumber *)rgbForAccentColorId:(NSInteger)colorId;

- (void)sendContactFirstName:(NSString *)firstName
					   vcard:(NSString *)vcard
					 options:(nullable NSDictionary *)options;

@property (nonatomic, readonly) NSDictionary *me;
@property (nonatomic, readonly, getter=isFrozen) BOOL isFrozen;
@property (nonatomic, assign) BOOL hasLiveShare;

@end
]==]

local SERVICE = "TGFixtureService"

local function client(text)
    return facade.client_api({{path = "src/TDLibClient/TGClient+Fixture.h", text = text or CLIENT}})
end

local function methods_of(entries, text)
    local methods, problem = facade.resolve(SERVICE, entries, client(text))
    tree.ensure(methods, "the fixture spec should resolve: " .. (problem or ""))
    return methods
end

local function render(methods)
    return facade.header(SERVICE, methods, {}) .. facade.implementation(SERVICE, methods)
end

local function refusal(entries, text)
    local methods, problem = facade.resolve(SERVICE, entries, client(text))
    return methods and "" or problem
end

function self_test()
    local known = client()
    tree.ensure(known["statusForUser:completion:"].sign == "-", "an instance method keeps its sign")
    tree.ensure(known["statusForUser:completion:"].ret == "void", "a void return is copied without its annotations")
    tree.ensure(known["statusForUser:completion:"].params[2].type == "void (^)(NSString *status, TDError *error)",
        "a block parameter is copied with its nullability stripped")
    tree.ensure(known["savedMessagesChatId"] and #known["savedMessagesChatId"].params == 0, "a unary selector has no parameters")
    tree.ensure(known["rgbForAccentColorId:"].sign == "+", "a class method on TGClient is read as a class method")
    tree.ensure(known["me"].property and known["me"].ret == "NSDictionary *", "a property is read with its declared type")
    tree.ensure(known["isFrozen"].ret == "BOOL", "a BOOL property is read as BOOL")

    local plain = methods_of({"statusForUser:completion:", "savedMessagesChatId", "rgbForAccentColorId:"})
    local text = render(plain)
    tree.ensure(text:find("+ (void)statusForUser:(int64_t)userId\n\tcompletion:(void (^)(NSString *status, TDError *error))completion;", 1, true),
        "a generated declaration keeps the TGClient parameters, one keyword per line after the first")
    tree.ensure(text:find("[[TGClient shared] statusForUser:userId completion:completion];", 1, true),
        "a generated instance forwarder sends to the shared client")
    tree.ensure(text:find("return [[TGClient shared] savedMessagesChatId];", 1, true),
        "a non-void forwarder returns the value it forwards")
    tree.ensure(text:find("return [TGClient rgbForAccentColorId:colorId];", 1, true),
        "a class method on TGClient is forwarded to the class, not the shared instance")
    tree.ensure(text:find("@class TDError;", 1, true) and not text:find("@class BOOL", 1, true),
        "object types in signatures are forward declared, and only object types")

    local pinned = methods_of({{"sendContactFirstName:vcard:options:", pin = {vcard = '@""', options = "nil"}}})
    tree.ensure(pinned[1].selector == "sendContactFirstName:", "a pinned argument leaves the public selector")
    tree.ensure(render(pinned):find('[[TGClient shared] sendContactFirstName:firstName vcard:@"" options:nil];', 1, true),
        "a pinned argument is sent as its literal")

    local renamed = methods_of({{"isFrozen", as = "frozen"}})
    tree.ensure(renamed[1].selector == "frozen" and #renamed[1].params == 0, "as renames a unary selector")
    tree.ensure(render(renamed):find("return [[TGClient shared] isFrozen];", 1, true), "a renamed forwarder sends the TGClient selector")

    tree.ensure(refusal({"nope:"}):find("TGClient declares no selector nope:", 1, true),
        "a spec that names a selector TGClient does not declare is refused")
    tree.ensure(refusal({"savedMessagesChatId", "savedMessagesChatId"}):find("is exposed twice", 1, true),
        "a selector exposed twice in one spec is refused")
    tree.ensure(refusal({{"sendContactFirstName:vcard:options:", pin = {nope = "nil"}}}):find("is not a keyword", 1, true),
        "a pin that names no keyword of its selector is refused")
    tree.ensure(refusal({{"sendContactFirstName:vcard:options:", pin = {sendContactFirstName = "nil", vcard = "nil", options = "nil"}}})
        :find("every argument is pinned", 1, true), "a pin that removes every argument needs as")
    tree.ensure(refusal({{"sendContactFirstName:vcard:options:", as = "onlyOne:"}}):find("does not take 3 argument(s)", 1, true),
        "as with the wrong number of keywords is refused")
    tree.ensure(refusal({"savedMessagesChatId"}, CLIENT .. "\n- (int)savedMessagesChatId;\n"):find("different signatures", 1, true),
        "a selector declared with two different signatures is refused")
    tree.ensure(refusal({"savedMessagesChatId"}, CLIENT .. "\n- (int64_t)savedMessagesChatId;\n") == "",
        "a selector declared twice with the same signature is accepted")

    local collide = "@implementation TGFixtureService\n\n+ (NSDictionary *)me {\n\treturn nil;\n}\n\n@end\n"
    local found = facade.collisions(methods_of({"me"}), "src/Services/TGFixtureService.m", collide)
    tree.ensure(#found == 1 and found[1]:find("^src/Services/TGFixtureService.m:3 me is generated"),
        "a generated method that the hand-written class also defines is reported with its line")
    tree.ensure(#facade.collisions(methods_of({"savedMessagesChatId"}), "src/Services/TGFixtureService.m", collide) == 0,
        "a generated method nobody writes by hand is not reported")
    local instance = "@implementation TGFixtureService\n\n- (NSDictionary *)me {\n\treturn nil;\n}\n\n@end\n"
    tree.ensure(#facade.collisions(methods_of({"me"}), "src/Services/TGFixtureService.m", instance) == 0,
        "an instance method with the same selector is not a collision")

    local reversed = {{path = "src/TDLibClient/TGClient+Zed.h", text = CLIENT}, {path = "src/TDLibClient/TGClient+Alpha.h", text = CLIENT}}
    local forward = {{path = "src/TDLibClient/TGClient+Alpha.h", text = CLIENT}, {path = "src/TDLibClient/TGClient+Zed.h", text = CLIENT}}
    local one = render(facade.resolve(SERVICE, {"statusForUser:completion:"}, facade.client_api(reversed)))
    local two = render(facade.resolve(SERVICE, {"statusForUser:completion:"}, facade.client_api(forward)))
    tree.ensure(one == two, "the generator is deterministic whatever order the TGClient headers are read in")

    local SENDERS = "- (void)tdGetOptionWithName:(NSString *)name completion:(nullable void (^)(TDOptionValue *_Nullable result, TDError *_Nullable error))completion;"
    local with_senders = facade.client_api({{path = "src/TDLibClient/TGClient+Fixture.h", text = CLIENT}, {path = "build/generated/tdlib/TGClient+TDSenders.h", text = SENDERS}})
    local option, problem = facade.resolve(SERVICE, {{"tdGetOptionWithName:completion:", as = "optionNamed:completion:"}}, with_senders)
    tree.ensure(option, "a generated sender resolves through as: " .. (problem or ""))
    tree.ensure(render(option):find("[[TGClient shared] tdGetOptionWithName:name completion:completion];", 1, true),
        "a generated sender is forwarded under its own selector")

    local live = methods_of({{"hasLiveShare", writable = true}})
    tree.ensure(#live == 2 and live[1].selector == "hasLiveShare" and live[2].selector == "setHasLiveShare:",
        "a writable property is exposed as its getter and a setter, in that order")
    local live_text = render(live)
    tree.ensure(live_text:find("+ (BOOL)hasLiveShare {\n\treturn [[TGClient shared] hasLiveShare];\n}", 1, true),
        "the getter of a writable property is forwarded as a read")
    tree.ensure(live_text:find("+ (void)setHasLiveShare:(BOOL)value {\n\t[TGClient shared].hasLiveShare = value;\n}", 1, true),
        "the setter of a writable property is forwarded as an assignment to the shared client")
    tree.ensure(refusal({{"me", writable = true}}):find("read-only", 1, true),
        "a writable entry on a read-only property is refused")
    tree.ensure(refusal({{"isFrozen", writable = true}}):find("custom getter", 1, true),
        "a writable entry on a property with a custom getter is refused")
    tree.ensure(refusal({{"savedMessagesChatId", writable = true}}):find("needs a property", 1, true),
        "a writable entry on a method is refused")
    tree.ensure(refusal({{"hasLiveShare", writable = true, as = "live:"}}):find("neither pin nor as", 1, true),
        "a writable entry takes no as, so the setter name cannot be chosen twice")
    tree.ensure(refusal({"hasLiveShare", {"hasLiveShare", writable = true}}):find("exposed twice", 1, true),
        "a writable property that is also listed as a getter is refused as exposed twice")

    print("lint-service-facade: self-test passed")
end

function main(args)
    local outputs, problems = generate.build(tree.root())
    if #problems > 0 then
        for _, problem in ipairs(problems) do print(problem) end
        print(string.format("lint-service-facade: %d problem(s)", #problems))
        return 1
    end
    local files = 0
    for _ in pairs(outputs) do files = files + 1 end
    print(string.format("lint-service-facade: %d generated file(s), no collision with hand-written code", files))
    return 0
end

import("generate", {rootdir = os.scriptdir()})
local contains = import("lib.text", {rootdir = path.join(os.scriptdir(), "..")}).contains

local SCHEMA = [[
chatEventAlpha = ChatEventAction;
chatEventBeta new_title:string = ChatEventAction;
chatEventGamma new_flag:Bool = ChatEventAction;
]]

local ENGLISH = [[
"ChatEvents.Joined" = "%@ joined";
"ChatEvents.ChangedTheTitleTo" = "%@ changed the title to \"%@\"";
"ChatEvents.ChangedTheBackground" = "%@ changed the background";
"ChatEvents.RemovedTheBackground" = "%@ removed the background";
"ChatEvents.UnknownAction" = "Unknown action";
"ChatEvents.UnknownMemberName" = "a member";
]]

local ENGLISH_WITHOUT_MEMBER = ENGLISH:gsub('"ChatEvents%.UnknownMemberName" = "a member";\n', "")

local function complete()
    return {
        chatEventAlpha = {key = "Joined"},
        chatEventBeta = {key = "ChangedTheTitleTo", text = "new_title"},
        chatEventGamma = {choose = "new_flag", yes = "ChangedTheBackground", no = "RemovedTheBackground"},
    }, {}
end

local function run(covered, unsupported, english)
    return generate.plan(SCHEMA, covered, unsupported, english or ENGLISH)
end

local function expect_problem(covered, unsupported, fragment, english)
    local result = run(covered, unsupported, english)
    for _, problem in ipairs(result.problems) do
        if problem:find(fragment, 1, true) then
            return
        end
    end
    error(string.format("expected a problem containing %q, got: %s", fragment, table.concat(result.problems, " | ")))
end

local covered, unsupported = complete()
local result = run(covered, unsupported)
assert(#result.problems == 0, "a complete spec must have no problems: " .. table.concat(result.problems, " | "))
local typo_covered, typo_unsupported = complete()
typo_covered.chatEventAlpha.colour = true
assert(contains(table.concat(run(typo_covered, typo_unsupported).problems, " | "), "chatEventAlpha: unknown key colour"), "a covered action with an unknown key must be a problem")
assert(contains(result.implementation, "\t\tcase TDChatEventActionKindChatEventAlpha: return TGStr_ChatEvents_Joined(who);"),
    "a key-only action must return its accessor with who")
assert(contains(result.implementation, "TGStr_ChatEvents_ChangedTheTitleTo(who, ((TDChatEventBeta *)action).tdNewTitle ?: @\"\")"),
    "a string field must be passed as the text argument with an empty-string default")
assert(contains(result.implementation, "((TDChatEventGamma *)action).tdNewFlag ? TGStr_ChatEvents_ChangedTheBackground(who) : TGStr_ChatEvents_RemovedTheBackground(who)"),
    "a choose entry must select its yes or no key on the field")
assert(contains(result.implementation, "\t\tcase TDChatEventActionKindUnknown: return TGStr_ChatEvents_UnknownAction();"),
    "the unknown kind must return the declared unknown-action text")
assert(contains(result.implementation, "\tNSString *targetName = target.length ? target : TGStr_ChatEvents_UnknownMemberName();"),
    "an unresolved target must render the declared unknown-member text")

covered, unsupported = complete()
expect_problem(covered, unsupported, "ChatEvents.UnknownMemberName is not a key of en.lproj", ENGLISH_WITHOUT_MEMBER)
assert(contains(result.rows, '@{@"action" : @{@"@type" : @"chatEventAlpha"}, @"key" : @"Joined", @"actor" : @YES, @"target" : @NO},'),
    "the coverage rows must name each covered action with its key")
assert(contains(result.rows, '@"action" : @{@"@type" : @"chatEventGamma", @"new_flag" : @YES}, @"key" : @"ChangedTheBackground"'),
    "a choose entry must get a row that sets its field for the yes key")

covered, unsupported = complete()
covered.chatEventAlpha = nil
expect_problem(covered, unsupported, "chatEventAlpha is neither covered nor listed as unsupported")

covered, unsupported = complete()
covered.chatEventAlpha = {key = "Nope"}
expect_problem(covered, unsupported, "ChatEvents.Nope is not a key of en.lproj")

covered, unsupported = complete()
covered.chatEventAlpha = {key = "ChangedTheTitleTo"}
expect_problem(covered, unsupported, "ChatEvents.ChangedTheTitleTo takes 2 argument(s) where the spec passes 1")

covered, unsupported = complete()
covered.chatEventBeta = {key = "ChangedTheTitleTo", text = "new_missing"}
expect_problem(covered, unsupported, "has no string or number field new_missing")

covered, unsupported = complete()
covered.chatEventBeta = {key = "ChangedTheTitleTo", text = "new_title", target = true}
expect_problem(covered, unsupported, "ChatEvents.ChangedTheTitleTo takes 2 argument(s) where the spec passes 3")

covered, unsupported = complete()
covered.chatEventAlpha = {}
expect_problem(covered, unsupported, "chatEventAlpha needs exactly one of helper, choose or key")

covered, unsupported = complete()
covered.chatEventAlpha = {key = "Joined", helper = "TGCMSomething"}
expect_problem(covered, unsupported, "chatEventAlpha needs exactly one of helper, choose or key")

covered, unsupported = complete()
covered.chatEventGamma = {choose = "new_flag", yes = "ChangedTheBackground"}
expect_problem(covered, unsupported, "chatEventGamma chooses by new_flag and needs both yes and no keys")

covered, unsupported = complete()
covered.chatEventAlpha = {helper = "TGCMAlphaText", text = "new_title"}
expect_problem(covered, unsupported, "chatEventAlpha takes a text field only with key")

covered, unsupported = complete()
covered.chatEventGamma = {choose = "new_flag", yes = "ChangedTheBackground", no = "RemovedTheBackground", text = "new_title"}
expect_problem(covered, unsupported, "chatEventGamma takes a text field only with key")

covered, unsupported = complete()
covered.chatEventAlpha = nil
unsupported.chatEventAlpha = "declared unsupported"
result = run(covered, unsupported)
assert(#result.problems == 0, "an action listed as unsupported with a reason must pass: " .. table.concat(result.problems, " | "))
assert(contains(result.implementation, "\t\tcase TDChatEventActionKindChatEventAlpha: return TGStr_ChatEvents_UnknownAction();"),
    "an unsupported action must render the declared unknown-action text")

covered, unsupported = complete()
unsupported.chatEventAlpha = ""
expect_problem(covered, unsupported, "chatEventAlpha is both covered and listed as unsupported")

covered, unsupported = complete()
unsupported.chatEventDelta = "gone"
expect_problem(covered, unsupported, "chatEventDelta is listed as unsupported but is not a ChatEventAction")

covered, unsupported = complete()
covered.chatEventDelta = {key = "Joined"}
expect_problem(covered, unsupported, "chatEventDelta is covered but is not a ChatEventAction")

covered, unsupported = complete()
covered.chatEventAlpha = nil
unsupported.chatEventAlpha = ""
expect_problem(covered, unsupported, "chatEventAlpha is listed as unsupported without a reason")

print("chat events self-test: ok")

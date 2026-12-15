local schema = import("lib.tdlib_schema", {rootdir = path.join(os.scriptdir(), "..")})
local model = import("lib.tdlib_model", {rootdir = path.join(os.scriptdir(), "..")})
import("repository", {rootdir = os.scriptdir()})
import("routing", {rootdir = os.scriptdir()})
local contains = import("lib.text", {rootdir = path.join(os.scriptdir(), "..")}).contains

local SCHEMA = [[
double ? = Double;
string ? = String;

int32 = Int32;
int53 = Int53;
int64 = Int64;
bytes = Bytes;

boolFalse = Bool;
boolTrue = Bool;

vector {t:Type} # [ t ] = Vector t;

chatPosition order:int64 = ChatPosition;

error code:int32 message:string = Error;

chat id:int53 title:string positions:vector<chatPosition> = Chat;

updateChatTitle chat_id:int53 title:string = Update;
updateChatLastMessage chat_id:int53 positions:vector<chatPosition> = Update;
updateChatHidden chat_id:int53 title:string = Update;
updateNewChat chat:chat = Update;
updateChatMuted chat_id:int53 = Update;
]]

local ROUTES = {
    {"ChatState", "UpdateChatTitle", "UpdateChatLastMessage"},
    {"NewChat", "UpdateNewChat"},
    {"Ignored", "UpdateChatHidden", "UpdateChatMuted"},
}

local function spec(overrides)
    local value = {
        entities = {chat = {ctor = "chat", id = "chat_id", keep_when_empty = {positions = true}}},
        excluded = {},
        ignored = {updateChatHidden = "declared for the self-test"},
    }
    for key, entry in pairs(overrides or {}) do
        value[key] = entry
    end
    return value
end

local function build(route_groups, spec_value)
    local m = model.build(schema.parse(SCHEMA))
    model.select_roots(m, {})
    return repository.files(m, spec_value, routing.group_map({groups = route_groups}))
end

local function expect(condition, message)
    if not condition then
        raise("repository self-test: " .. message)
    end
end


local function rejection(action)
    local message = nil
    try {
        function ()
            action()
        end,
        catch {
            function (errors)
                message = tostring(errors)
            end
        }
    }
    return message
end

function main()
    local outputs = build(ROUTES, spec())
    local header = outputs["TDChatRepository.h"]
    local implementation = outputs["TDChatRepository.m"]
    expect(header and implementation, "a repository header and implementation are emitted for the entity")
    expect(contains(implementation, "return [chat withTitle:update.title];"), "a single field is applied through its copy method")
    expect(contains(implementation, "if (update.positions.count)\n\t\tchanged = [changed withPositions:update.positions];"), "a field marked keep-when-empty is applied only when it carries elements")
    expect(contains(implementation, "return update.chat;"), "an update that carries the entity replaces it with the carried object")
    expect(contains(implementation, "case TDUpdateKindUpdateChatTitle:") and not contains(implementation, "default:"), "the dispatcher names each patch and has no default")
    expect(contains(implementation, "\t\tcase TDUpdateKindUnknown:\n\t\tcase TDUpdateKindUpdateChatHidden:\n\t\tcase TDUpdateKindUpdateChatMuted:\n\t\t\treturn nil;"), "every update kind the entity does not take is named and returns nil")
    expect(not contains(implementation, "applyChatHidden"), "a declared ignored update gets no method")
    expect(contains(header, "+ (TDChat *)applyChatTitle:(TDUpdateChatTitle *)update toChat:(TDChat *)chat;"), "the patch method is declared with the update class and the entity")

    local failure = rejection(function () build(ROUTES, spec({ignored = {}})) end)
    expect(failure and contains(failure, "updateChatHidden"), "an undeclared update routed to TGUpdateGroupIgnored must be rejected")

    failure = rejection(function () build(ROUTES, spec({ignored = {updateChatHidden = "x", updateChatMuted = "x"}})) end)
    expect(failure and contains(failure, "updateChatMuted"), "a declared ignored update that matches no entity must be rejected as stale")

    local unrouted = {
        {"ChatState", "UpdateChatLastMessage"},
        {"NewChat", "UpdateNewChat"},
        {"Ignored", "UpdateChatHidden", "UpdateChatMuted"},
    }
    failure = rejection(function () build(unrouted, spec()) end)
    expect(failure and contains(failure, "updateChatTitle"), "an update the route table does not name must be rejected")

    print("tdlib repository self-test passed")
end

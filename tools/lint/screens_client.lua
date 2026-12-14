import("tree", {rootdir = os.scriptdir()})

local CALL = [[\[\s*(?:\[\s*TGClient\s+shared\s*\]|TGClient)\s+\w]]
local DECL = [[TGClient\s*\*\s*\w+\s*=\s*\[\s*TGClient\s+shared\s*\]]

local function offenders_in(file, text)
    if not file:find("src/Screens/", 1, true) then return {} end
    local found = tree.hits(file, text, CALL,
        "calls TGClient from a screen; call the service that owns the request instead")
    for _, hit in ipairs(tree.hits(file, text, DECL,
        "takes the shared TGClient in a screen; read the value through its service")) do
        found[#found + 1] = hit
    end
    return found
end

function self_test()
    local file = "src/Screens/Chat/TGChatViewController+Data.m"
    tree.ensure(#offenders_in(file, "\t[[TGClient shared] savedMessagesChatId];\n") > 0,
        "a message to the shared client from a screen must be reported")
    tree.ensure(#offenders_in(file, "\tint64_t x = [TGClient presentationOfMessage:m];\n") > 0,
        "a class message to TGClient from a screen must be reported")
    tree.ensure(#offenders_in(file, "\tTGClient *client = [TGClient shared];\n") > 0,
        "a local shared client in a screen must be reported")
    tree.ensure(#offenders_in(file, "\t[TGMessageService presentationOfMessage:m];\n") == 0,
        "a service facade call is not a client call")
    tree.ensure(#offenders_in(file, "#import \"TGClient.h\"\n") == 0,
        "an import is not a call")
    tree.ensure(#offenders_in("src/TDLibClient/TGClient+ChatState.m", "\t[[TGClient shared] chatForId:1];\n") == 0,
        "the rule is about screens only")
end

function main(args)
    return tree.report("lint-screens-client", tree.scan(tree.root_argument(args), offenders_in),
        "screens reach TGClient only through service facades",
        "%d direct TGClient call(s) in a screen")
end

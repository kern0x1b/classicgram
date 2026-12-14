import("tree", {rootdir = os.scriptdir()})

local CALL = [[\[\s*(?:\[\s*TGClient\s+shared\s*\]|TGClient)\s+\w]]
local DECL = [[TGClient\s*\*\s*\w+\s*=\s*\[\s*TGClient\s+shared\s*\]]
local SCOPES = {"src/Screens/", "src/Views/"}

local function in_scope(file)
    for _, scope in ipairs(SCOPES) do
        if file:find(scope, 1, true) then return true end
    end
    return false
end

local function offenders_in(file, text)
    if not in_scope(file) then return {} end
    local found = tree.hits(file, text, CALL,
        "calls TGClient from the UI; call the service that owns the request instead")
    for _, hit in ipairs(tree.hits(file, text, DECL,
        "takes the shared TGClient in the UI; read the value through its service")) do
        found[#found + 1] = hit
    end
    return found
end

function self_test()
    local screen = "src/Screens/Chat/TGChatViewController+Data.m"
    local view = "src/Views/TGForwardPicker.m"
    tree.ensure(#offenders_in(screen, "\t[[TGClient shared] savedMessagesChatId];\n") > 0,
        "a message to the shared client from a screen must be reported")
    tree.ensure(#offenders_in(screen, "\tint64_t x = [TGClient presentationOfMessage:m];\n") > 0,
        "a class message to TGClient from a screen must be reported")
    tree.ensure(#offenders_in(screen, "\tTGClient *client = [TGClient shared];\n") > 0,
        "a local shared client in a screen must be reported")
    tree.ensure(#offenders_in(view, "\t[[TGClient shared] chatForId:1];\n") > 0,
        "a message to the shared client from a view must be reported")
    tree.ensure(#offenders_in(view, "\tTGClient *client = [TGClient shared];\n") > 0,
        "a local shared client in a view must be reported")
    tree.ensure(#offenders_in(screen, "\t[TGMessageService presentationOfMessage:m];\n") == 0,
        "a service facade call is not a client call")
    tree.ensure(#offenders_in(view, "\t[TGMessageService presentationOfMessage:m];\n") == 0,
        "a service call from a view is not a client call")
    tree.ensure(#offenders_in(screen, "#import \"TGClient.h\"\n") == 0,
        "an import is not a call")
    tree.ensure(#offenders_in("src/TDLibClient/TGClient+ChatState.m", "\t[[TGClient shared] chatForId:1];\n") == 0,
        "the rule is about the UI only")
    tree.ensure(#offenders_in("src/Services/TGChatService.m", "\t[[TGClient shared] chatForId:1];\n") == 0,
        "services are not UI")
end

function main(args)
    return tree.report("lint-ui-client", tree.scan(tree.root_argument(args), offenders_in),
        "screens and views reach TGClient only through service facades",
        "%d direct TGClient call(s) in the UI")
end

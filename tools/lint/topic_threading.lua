import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local THREAD_ONLY = "TGMessageTopicDictionary("
local HAND_BUILT = {'"messageTopicForum"', '"messageTopicThread"', '"messageTopicSavedMessages"', '"messageTopicDirectMessages"'}
local OWNER = "src/TDLibClient/TGMessageTopic.m"
local ALLOWED_WRAPPERS = {["src/TDLibClient/TGClient+Messages.m"] = {"TGMsgTopic"}}

local function allowed_spans(file, text)
    local spans = {}
    for _, name in ipairs(ALLOWED_WRAPPERS[file] or {}) do
        local m = regex.search("static NSDictionary \\*" .. name .. "\\([^)]*\\)\\s*\\{.*?\\n\\}", text, "s")
        if m then spans[#spans + 1] = {tree.line_at(text, m.start), tree.line_at(text, m.stop)} end
    end
    return spans
end

local function offenders_in(file, text)
    if file == OWNER then return {} end
    local spans = allowed_spans(file, text)
    local found = {}
    for number, line in ipairs(tree.split(text)) do
        local allowed = false
        for _, span in ipairs(spans) do allowed = allowed or (span[1] <= number and number <= span[2]) end
        if not allowed then
            if tree.contains_text(line, THREAD_ONLY) then
                found[#found + 1] = string.format("%s:%d: builds a topic from a thread alone; use TGTopicDictionary so a saved or direct-messages topic is not dropped", file, number)
            end
            if tree.contains_text(line, '@"@type" : ') and tree.contains_any(line, HAND_BUILT) then
                found[#found + 1] = string.format("%s:%d: names a topic kind by hand; use TGTopicDictionary so the kind follows the topic the message is being sent into", file, number)
            end
        end
    end
    return found
end

function self_test()
    local sender = "- (void)sendThing {\n\tNSDictionary *topic = TGMessageTopicDictionary(threadId, NO);\n}\n"
    local wrapper = "static NSDictionary *TGMsgTopic(int64_t threadId, BOOL chatIsForum) {\n"
        .. "\treturn TGMessageTopicDictionary(threadId, chatIsForum);\n}\n"
    tree.ensure(#offenders_in("src/TDLibClient/TGClient+Bots.m", sender) > 0, "a bare sender must be reported")
    tree.ensure(#offenders_in("src/TDLibClient/TGClient+Messages.m", wrapper) == 0, "the allowed wrapper must pass")
    tree.ensure(#offenders_in("src/TDLibClient/TGClient+Bots.m", wrapper) > 0, "the wrapper is allowed in one file only")
    tree.ensure(#offenders_in("src/TDLibClient/TGClient+Bots.m", '@"topic_id"\n') == 0, "unrelated code must pass")
    tree.ensure(#offenders_in("src/TDLibClient/TGClient+MessageContent.m",
        '\trequest[@"topic_id"] = @{@"@type" : @"messageTopicForum"};\n') > 0,
        "a hand-named topic kind must be reported")
end

function main(args)
    local reported = tree.scan(tree.root_argument(args), offenders_in, nil, {})
    if #reported > 0 then
        for _, line in ipairs(reported) do print("lint-topic-threading: " .. line) end
        return 1
    end
    print("lint-topic-threading: every request builds its topic from the full topic triple")
    return 0
end

local model = import("tools.lib.tdlib_model", {rootdir = os.projectdir()})
local schema = import("tools.lib.tdlib_schema", {rootdir = os.projectdir()})
import("tools.tdlib.route_spec", {rootdir = os.projectdir()})
import("tools.tdlib.routing", {rootdir = os.projectdir()})
import("tools.tdlib.dispatching", {rootdir = os.projectdir()})

local UPDATE_HANDLING = "src/TDLibClient/TGClient+UpdateHandling.m"

function main(args)
    local m = model.build(schema.parse(io.readfile(path.join(os.projectdir(), "tdlib", "td_api.tl"))))
    model.select_roots(m, {})
    local spec = route_spec.spec()
    local counts = routing.check(m, spec)
    dispatching.files(spec)
    local source = io.readfile(path.join(os.projectdir(), UPDATE_HANDLING))
    local bodies = 0
    for _, row in ipairs(spec.dispatch) do
        if row.body then
            bodies = bodies + 1
            local signature = "- (void)" .. row.body .. ":(NSDictionary *)obj typed:(TDUpdate *)typed {"
            if not source:find(signature, 1, true) then
                raise(string.format("update-routes: %s names body %s, which %s does not define", row[1], row.body, UPDATE_HANDLING))
            end
        end
    end
    print(string.format("update-routes: %d kinds routed exactly once, %d chat-id kinds, %d dispatch rows (%d bodies)", counts.kinds, counts.chat_ids, #spec.dispatch, bodies))
    return 0
end

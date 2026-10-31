import("tools.tdlib.model", {rootdir = os.projectdir()})
import("tools.tdlib.schema", {rootdir = os.projectdir()})
import("tools.tdlib.route_spec", {rootdir = os.projectdir()})
import("tools.tdlib.routing", {rootdir = os.projectdir()})

function main(args)
    local m = model.build(schema.parse(io.readfile(path.join(os.projectdir(), "tdlib", "td_api.tl"))))
    model.select_roots(m, {})
    local counts = routing.check(m, route_spec.spec())
    print(string.format("update-routes: %d kinds routed exactly once, %d chat-id kinds", counts.kinds, counts.chat_ids))
    return 0
end

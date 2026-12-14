import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local SCOPE = {TDLibClient = true, Storage = true, Stores = true, Wire = true}
local ABOVE = {Screens = true, Views = true, App = true}
local THEME_HEADER = "Theme/TGTheme.h"
local THEME_SOURCE = "Theme/TGTheme.m"
local INCLUDE = [==[#\s*(?:import|include)\s*"([^"]+)"]==]
local DIRECTIVE = [==[^\s*#\s*\w+\s]==]
local UI_SYMBOL = [==[\bUI[A-Z]\w*]==]
local ALLOWED = {
    UIApplication = "platform: background tasks and app state, nothing is drawn",
    UIApplicationStateActive = "platform: reads the app state, nothing is drawn",
    UIApplicationStateBackground = "platform: reads the app state, nothing is drawn",
    UIBackgroundTaskInvalid = "platform: background task handle, nothing is drawn",
    UIBackgroundTaskIdentifier = "platform: background task handle, nothing is drawn",
    UIDevice = "platform: reads the device model or OS version, nothing is drawn",
    UIImage = "data: the disk cache stores and returns decoded images, it draws nothing",
    UIImagePNGRepresentation = "data: serialises an image to bytes for the disk cache",
    UILocalNotification = "platform: scheduling local notifications is the notification manager's job",
}

local function basename(relpath)
    return relpath:match("([^/]*)$")
end

local function dirname(relpath)
    return relpath:match("^(.*)/[^/]*$") or ""
end

local function package_of(relpath)
    return relpath:match("^([^/]+)") or relpath
end

local function disallowed_symbols(text)
    local found = {}
    for number, line in ipairs(tree.split(text)) do
        if not regex.search(DIRECTIVE, line, "") then
            for _, m in ipairs(regex.finditer(UI_SYMBOL, line, "")) do
                local symbol = regex.group(m, 0)
                if not ALLOWED[symbol] then
                    found[#found + 1] = {line = number, symbol = symbol}
                end
            end
        end
    end
    return found
end

local function header_index(order)
    local index = {}
    for _, relpath in ipairs(order) do
        if relpath:sub(-2) == ".h" then
            local base = basename(relpath)
            index[base] = index[base] or {}
            table.insert(index[base], relpath)
        end
    end
    return index
end

local function include_edges(relpath, text, headers)
    local edges = {}
    for number, line in ipairs(tree.split(text)) do
        local m = regex.search(INCLUDE, line, "")
        if m then
            local imported = regex.group(m, 1)
            local candidates = headers[basename(imported)] or {}
            local same_dir = {}
            for _, candidate in ipairs(candidates) do
                if dirname(candidate) == dirname(relpath) then same_dir[#same_dir + 1] = candidate end
            end
            for _, candidate in ipairs(#same_dir > 0 and same_dir or candidates) do
                edges[#edges + 1] = {line = number, imported = imported, target = candidate}
            end
        end
    end
    return edges
end

local function forbidden_reason(relpath, symbols)
    local top = package_of(relpath)
    if ABOVE[top] then return top .. " layer" end
    if relpath == THEME_HEADER or relpath == THEME_SOURCE then return "TGTheme" end
    if not SCOPE[top] and #symbols[relpath] > 0 then return "UI symbol " .. symbols[relpath][1].symbol end
    return nil
end

local function first_reach(start, includes, symbols)
    local parent = {[start] = false}
    local queue = {start}
    local head = 1
    while head <= #queue do
        local node = queue[head]
        head = head + 1
        local why = forbidden_reason(node, symbols)
        if why then
            local chain = {}
            local current = node
            while current do
                table.insert(chain, 1, current)
                current = parent[current]
            end
            return {node = node, why = why, chain = table.concat(chain, " -> ")}
        end
        for _, edge in ipairs(includes[node]) do
            if parent[edge.target] == nil then
                parent[edge.target] = node
                queue[#queue + 1] = edge.target
            end
        end
    end
    return false
end

local function analyse(files)
    local order = {}
    for relpath in pairs(files) do order[#order + 1] = relpath end
    table.sort(order)
    local headers = header_index(order)
    local symbols, includes = {}, {}
    for _, relpath in ipairs(order) do
        symbols[relpath] = disallowed_symbols(files[relpath])
        includes[relpath] = include_edges(relpath, files[relpath], headers)
    end
    local found, reach = {}, {}
    for _, relpath in ipairs(order) do
        if SCOPE[package_of(relpath)] then
            for _, s in ipairs(symbols[relpath]) do
                found[#found + 1] = {path = "src/" .. relpath, line = s.line,
                    reason = string.format("uses %s; drawing belongs in App or Screens", s.symbol)}
            end
            for _, edge in ipairs(includes[relpath]) do
                if reach[edge.target] == nil then reach[edge.target] = first_reach(edge.target, includes, symbols) end
                local hit = reach[edge.target]
                if hit then
                    found[#found + 1] = {path = "src/" .. relpath, line = edge.line,
                        reason = string.format("includes %s, which reaches %s (%s) via %s",
                            edge.imported, hit.node, hit.why, hit.chain)}
                end
            end
        end
    end
    return found
end

function self_test()
    local function count(files)
        return #analyse(files)
    end
    tree.ensure(count({["Storage/A.m"] = '#import "TGView.h"\n', ["Views/TGView.h"] = "@interface TGView : NSObject\n@end\n"}) == 1,
        "a direct include of Views from Storage must be reported")
    tree.ensure(count({["Stores/B.m"] = "\tUIView *v = nil;\n"}) == 1,
        "a UIView in a lower layer must be reported")
    tree.ensure(count({["Storage/C.m"] = "\t[UIApplication sharedApplication];\n\tUIImage *i = nil;\n"}) == 0,
        "UIApplication and UIImage are allowed symbols")
    tree.ensure(count({["Storage/K.m"] = "\tUILabel *n = nil;\n"}) == 1,
        "an unlisted UI class in a lower layer must be reported")
    tree.ensure(count({["Storage/N.m"] = "\tUILocalNotification *n = nil;\n"}) == 0,
        "scheduling local notifications is an allowed platform symbol")
    tree.ensure(count({["Storage/D.m"] = '#import "TGUtil.h"\n', ["Utilities/TGUtil.h"] = '#import "TGLabelHolder.h"\n',
        ["Utilities/TGLabelHolder.h"] = "@interface TGLabelHolder : NSObject\n@property (nonatomic, strong) UILabel *label;\n@end\n"}) == 1,
        "a transitive include reaching a UILabel header must be reported")
    tree.ensure(count({["Storage/E.h"] = '#import "F.h"\n', ["Storage/F.h"] = '#import "TGChat.h"\n',
        ["Screens/Chat/TGChat.h"] = "@interface TGChat : NSObject\n@end\n"}) == 2,
        "a chain through a lower-layer header into Screens must be reported at every include")
    tree.ensure(count({["Stores/G.h"] = "#import <UIKit/UIKit.h>\n@interface G : NSObject\n@end\n"}) == 0,
        "an umbrella UIKit import is not a symbol use")
    tree.ensure(count({["TDLibClient/H.m"] = '#import "TGTheme.h"\n', ["Theme/TGTheme.h"] = "@interface TGTheme : NSObject\n@end\n"}) == 1,
        "an include of TGTheme from TDLibClient must be reported")
    tree.ensure(count({["Utilities/I.m"] = "\tUIView *v;\n"}) == 0,
        "packages outside the lower layers are not checked by this rule")
    tree.ensure(count({["TDLibClient/J.m"] = '#import "TGDiskCache.h"\n',
        ["Storage/TGDiskCache.h"] = "@interface TGDiskCache : NSObject\n- (UIImage *)imageForKey:(NSString *)key;\n@end\n"}) == 0,
        "a disk cache returning UIImage is allowed")
    tree.ensure(count({["Wire/L.h"] = '#include "M.h"\n', ["Views/M.h"] = "@interface M : NSObject\n@end\n"}) == 1,
        "the #include form must be followed like #import")
end

function main(args)
    local files = {}
    for _, file in ipairs(tree.walk(tree.src(), tree.all_sources(), {})) do
        files[tree.relative(file):sub(#"src/" + 1)] = tree.read(file)
    end
    return tree.report("lint-lower-layer-ui", analyse(files),
        "TDLibClient, Storage, Stores and Wire draw no UI and reach no screen, theme or view",
        "%d lower-layer UI or screen dependency(ies)")
end

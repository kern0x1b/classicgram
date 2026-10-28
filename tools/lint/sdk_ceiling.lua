import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local TINT_RECEIVER_OK = [[(navigationBar|toolbar|tabBar|searchBar|navigationController|barTintColor|tg_setTintColor|UISearchBar|UINavigationBar|UIToolbar|UITabBar)]]
local BANNED = {
    {"UICollectionView", [[\bUICollectionView\w*\b]], "iOS 6 has no UICollectionView; every list here is a UITableView"},
    {"UIAlertController", [[\bUIAlertController\b]], "iOS 8; use UIAlertView or UIActionSheet"},
    {"WKWebView", [[\bWKWebView\b]], "iOS 8; use UIWebView"},
    {"UNUserNotificationCenter", [[\bUNUserNotificationCenter\b]], "iOS 10; use UILocalNotification"},
    {"NSLayoutConstraint", [[\bNSLayoutConstraint\b|\bNSLayoutAnchor\b]], "Auto Layout is not used on this target; compute frames"},
    {"estimatedRowHeight", [[\bestimatedRowHeight\b]], "iOS 7; the table asks for every row height here"},
    {"UITableViewAutomaticDimension", [[\bUITableViewAutomaticDimension\b]], "iOS 8 self-sizing; it is -1 on this target, so return a real height (1 for a hairline footer)"},
    {"tintAdjustmentMode", [[\btintAdjustmentMode\b]], "iOS 7"},
    {"base64 NSData category", [[\bbase64EncodedStringWithOptions\b|\bbase64EncodedDataWithOptions\b|\binitWithBase64EncodedString\b|\binitWithBase64EncodedData\b]],
        "iOS 7; use TGBase64Encode/TGBase64Decode - the iOS 7 category throws unrecognized selector on this target, which crashed the first launch on a fresh database"},
    {"UIBlurEffect", [[\bUIBlurEffect\b|\bUIVisualEffectView\b]], "iOS 8"},
    {"CallKit", [[\bCXProvider\b|\bCXCallController\b|<CallKit/]], "iOS 10; the SpringBoard tweak provides the call UI instead"},
    {"PushKit", [[\bPKPushRegistry\b|<PushKit/]], "iOS 8"},
    {"LocalAuthentication", [[\bLAContext\b|<LocalAuthentication/]], "iOS 8, and the supported hardware has no sensor"},
    {"VideoToolbox", [[\bVTCompressionSession\w*\b|\bVTDecompressionSession\w*\b|<VideoToolbox/]], "iOS 8; the vendored VP8 codec is the encode and decode path"},
    {"UIView.tintColor", [[(?<![A-Za-z0-9_])\w*\.tintColor\b]], "UIView.tintColor is iOS 7; use tg_setTintColor: or a theme colour"},
}

local function inside_string_literal(line, start)
    local cps = regex.decode(line).cps
    local quotes, index = 0, 0
    while index < start do
        local character = cps[index + 1]
        if character == 92 then
            index = index + 2
        else
            if character == 34 then
                quotes = quotes + 1
            end
            index = index + 1
        end
    end
    return quotes % 2 == 1
end

local function offenders()
    local found = {}
    for _, file in ipairs(tree.walk(tree.src(), tree.all_sources(), {})) do
        for number, line in ipairs(tree.split(tree.read(file))) do
            for _, rule in ipairs(BANNED) do
                local label, pattern, why = rule[1], rule[2], rule[3]
                local m = regex.search(pattern, line, "")
                if m and not inside_string_literal(line, m.start)
                    and not (label == "UIView.tintColor" and regex.search(TINT_RECEIVER_OK, line, "")) then
                    found[#found + 1] = {path = tree.relative(file), line = number, label = label, why = why,
                        text = line:match("^%s*(.-)%s*$")}
                end
            end
        end
    end
    return found
end

function main()
    local found = offenders()
    if #found == 0 then
        print("lint-sdk-ceiling: no API above the iOS 6 SDK ceiling in src/")
        return 0
    end
    for _, entry in ipairs(found) do
        print(string.format("%s:%d: %s — %s", entry.path, entry.line, entry.label, entry.why))
        print("    " .. entry.text)
    end
    print(string.format("lint-sdk-ceiling: %d use(s) of API the iOS 6 SDK does not have", #found))
    return 1
end

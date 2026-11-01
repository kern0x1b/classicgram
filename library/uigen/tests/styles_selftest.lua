local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local styles = import("spec.styles", {rootdir = path.join(ROOT, "uigen")})
local png = import("spec.png", {rootdir = path.join(ROOT, "uigen")})

local checks, failures = 0, 0

local function expect(condition, label, detail)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        io.write("FAIL " .. label .. (detail and (": " .. detail) or "") .. "\n")
    end
end

local function attempt(fn, a, b, c)
    local result, failure
    try {
        function () result = fn(a, b, c) end,
        catch {
            function (err) failure = tostring(err or "failed") end
        }
    }
    if failure then
        return false, failure
    end
    return true, result
end

local function has(text, fragment)
    return text:find(fragment, 1, true) ~= nil
end

local function block_of(text, symbol)
    local start = text:find("UGStyleEntries_" .. symbol .. "[] = {", 1, true)
    if not start then
        return ""
    end
    return text:sub(start, text:find("};", start, true))
end

local IMAGES = {
    HeaderButton = {width = 40, height = 60, scale = 2},
    HeaderButton_Pressed = {width = 40, height = 60, scale = 2},
    HeaderButton_Blue = {width = 200, height = 60, scale = 2},
    HeaderButton_Blue_Pressed = {width = 200, height = 60, scale = 2},
    Plain = {width = 20, height = 30, scale = 1},
}

local function lookup(name)
    return IMAGES[name]
end

local function errors_text(source)
    local ok, text = attempt(function ()
        local compiled, errors = styles.compile_styles(source, "test.ts", lookup)
        if compiled then
            return ""
        end
        return table.concat(errors, "\n")
    end)
    if ok then
        return text
    end
    return "raised: " .. text
end

local function sheet(tokens, body)
    return "export const tokens = " .. tokens .. ";\nexport const styles = StyleSheet.create(" .. body .. ");\n"
end

local function colour_checks()
    expect(styles.colour_of("#FFFFFF") == 0xFFFFFFFF, "#FFFFFF is opaque white")
    expect(styles.colour_of("#11223344") == 0x11223344, "#rrggbbaa keeps its alpha")
    expect(styles.colour_of("rgb(1, 0.5, 0)") == 0xFF8000FF, "rgb takes 0 to 1 floats", tostring(styles.colour_of("rgb(1, 0.5, 0)")))
    expect(styles.colour_of("rgb(2, 0, 0)") == nil, "rgb above 1 is refused")
    expect(styles.colour_of("#12345") == nil, "a five digit hex is refused")
    expect(styles.colour_of("rgba(256, 0, 0, 1)") == nil, "rgba above 255 is refused")
end

local function path_checks()
    local ops = styles.parse_path("M 0 0 L 10 0 C 10 5 5 10 0 10 Z")
    expect(ops and #ops == 4 and ops[3].op == "curve" and ops[3].x2 == 5 and ops[4].op == "close", "M, L, C and Z parse")
    local hv = styles.parse_path("M 0 0 H 10 V 10 Z")
    expect(hv and hv[2].x == 10 and hv[2].y == 0 and hv[3].x == 10 and hv[3].y == 10, "H and V keep the other coordinate")
    local after_close = styles.parse_path("M 4 4 L 8 8 Z H 9")
    expect(after_close and after_close[4].x == 9 and after_close[4].y == 4, "after Z the current point is the subpath start")
    local refusals = {
        {"m 0 0", "only absolute commands M, L, C, Z, H and V are allowed, found 'm'"},
        {"L 1 1", "the path starts with M"},
        {"M 0", "M takes 2 numbers"},
        {"M 0 0 2 3", "M takes 2 numbers"},
        {"Q 1 2", "found 'Q'"},
        {"M 0 1.2.3", "'1.2.3' is not a number"},
        {"", "the path is empty"},
    }
    for _, case in ipairs(refusals) do
        local _, message = styles.parse_path(case[1])
        expect(message and has(message, case[2]), "refuses path '" .. case[1] .. "'", tostring(message))
    end
    local function_text = styles.emit_path("tail", "M 0 0 L 6 0 L 0 10 Z")
    expect(has(function_text, "CGPathRef UGStylePath_tail(void) {"), "a path emits a function named for the path")
    expect(has(function_text, "CGPathMoveToPoint(path, NULL, 0, 0);"), "the move is emitted")
    expect(has(function_text, "CGPathAddLineToPoint(path, NULL, 6, 0);"), "the line is emitted")
    expect(has(function_text, "CGPathCloseSubpath(path);"), "the close is emitted")
    local _, name_message = styles.emit_path("1x", "M 0 0")
    expect(name_message == "path names are identifiers", "a path name must be an identifier", tostring(name_message))
end

local function image_checks()
    local function be32(n)
        return string.char(math.floor(n / 16777216) % 256, math.floor(n / 65536) % 256, math.floor(n / 256) % 256, n % 256)
    end
    local function png_header(width, height)
        return "\137PNG\r\n\26\n" .. "\0\0\0\13IHDR" .. be32(width) .. be32(height) .. "\8\6\0\0\0"
    end
    local dir = path.join(os.tmpdir(), "uigen-styles-selftest")
    os.tryrm(dir)
    os.mkdir(dir)
    io.writefile(path.join(dir, "Blue@2x.png"), png_header(200, 60), {encoding = "binary"})
    io.writefile(path.join(dir, "Plain.png"), png_header(20, 30), {encoding = "binary"})
    io.writefile(path.join(dir, "Broken.png"), "not a png at all", {encoding = "binary"})
    local blue = png.image_asset(dir, "Blue")
    expect(blue and blue.width == 200 and blue.height == 60 and blue.scale == 2, "the @2x asset is read in pixels with scale 2")
    local plain = png.image_asset(dir, "Plain")
    expect(plain and plain.width == 20 and plain.scale == 1, "a 1x asset has scale 1")
    expect(png.image_asset(dir, "Broken") == nil, "a file that is not a PNG has no asset")
    expect(png.image_asset(dir, "Missing") == nil, "a missing file has no asset")
    os.tryrm(dir)
end

colour_checks()
path_checks()
image_checks()

local header_path = path.join(ROOT, "uigen", "tests", "fixtures", "styles_header.ts")
local header, header_errors = styles.compile_styles(io.readfile(header_path), "styles_header.ts", lookup)
expect(header ~= nil, "the header fixture compiles", table.concat(header_errors or {}, "; "))
if header then
    local source_text = styles.emit_styles_source(header)
    local header_text = styles.emit_styles_header(header)
    expect(#header.variants == 12, "the header fixture gives 12 variants", tostring(#header.variants))
    for _, symbol in ipairs({"UGStyle_plate_normal_1x", "UGStyle_plate_pressed_2x", "UGStyle_plateDone_pressed_1x", "UGStyle_plateTitle_normal_2x", "UGStyle_plateTitleDone_normal_1x"}) do
        expect(has(header_text, "extern const UGStyleVariant " .. symbol .. ";"), "the header declares " .. symbol)
    end
    expect(has(header_text, "UGStyleEnum_fontWeight_bold,"), "the header has the bold enum")
    expect(has(block_of(source_text, "plate_normal_1x"), "{UGStyleProp_height, UGStyleKindNumber, {.number = 30}, -1},"), "height is 30 points")
    expect(has(block_of(source_text, "plate_normal_1x"), '{UGStyleProp_backgroundImage, UGStyleKindImage, {.image = "HeaderButton"}, -1},'), "plate has its image")
    expect(has(block_of(source_text, "plate_normal_1x"), "{UGStyleProp_capLeft, UGStyleKindNumber, {.number = 6}, -1},"), "plate caps at 6 points")
    expect(has(block_of(source_text, "plate_pressed_1x"), "UGStyleProp_capLeft") and has(block_of(source_text, "plate_pressed_1x"), '"HeaderButton_Pressed"'), "the pressed plate keeps the cap and takes its image")
    expect(has(block_of(source_text, "plateDone_normal_1x"), "{UGStyleProp_capLeft, UGStyleKindNumber, {.number = 50}, -1},"), "a 50% cap of the 200 pixel @2x asset is 50 points")
    expect(has(block_of(source_text, "plateTitle_normal_1x"), "{UGStyleProp_color, UGStyleKindColour, {.colour = 0xFFFFFFFFu}, -1},"), "the title colour is white")
    expect(has(block_of(source_text, "plateTitle_normal_1x"), "{UGStyleProp_textShadowColor, UGStyleKindColour, {.colour = 0x0E284D66u}, -1},"), "rgba(14, 40, 77, 0.4) packs to 0x0E284D66")
    expect(has(block_of(source_text, "plateTitleDone_normal_1x"), "{UGStyleProp_textShadowColor, UGStyleKindColour, {.colour = 0x0426514Du}, -1},"), "rgba(4, 38, 81, 0.3) packs to 0x0426514D")
    expect(has(block_of(source_text, "plateTitle_normal_1x"), "{UGStyleProp_textShadowOffset, UGStyleKindOffset, {.offset = {0, -1}}, -1},"), "the text shadow offset is an offset")
    expect(has(block_of(source_text, "plateTitle_normal_2x"), "{UGStyleProp_top, UGStyleKindNumber, {.number = -1}, -1},"), "the @2x title lifts by one point")
    expect(not has(block_of(source_text, "plateTitle_normal_1x"), "UGStyleProp_top"), "the 1x title does not lift")
    expect(has(header_text, "UGStyleEnum_fontWeight_bold,"), "the enum constant is in the header")
end

local bubble_path = path.join(ROOT, "uigen", "tests", "fixtures", "styles_bubble.ts")
local bubble, bubble_errors = styles.compile_styles(io.readfile(bubble_path), "styles_bubble.ts", lookup)
expect(bubble ~= nil, "the bubble fixture compiles", table.concat(bubble_errors or {}, "; "))
if bubble then
    local source_text = styles.emit_styles_source(bubble)
    local header_text = styles.emit_styles_header(bubble)
    expect(#bubble.overrides == 1 and bubble.overrides[1] == "bubbleOutOverride", "the one overridable token is named", table.concat(bubble.overrides, ","))
    expect(has(header_text, "UGStyleOverride_bubbleOutOverride,"), "the override has an id in the header")
    expect(has(block_of(source_text, "bubbleOutgoing_normal_1x"), "{UGStyleProp_backgroundColor, UGStyleKindColour, {.colour = 0xD3FBB1FFu}, UGStyleOverride_bubbleOutOverride},"), "bubbleOutgoing carries the overridable colour")
    expect(has(block_of(source_text, "tailOutgoing_normal_2x"), "UGStyleOverride_bubbleOutOverride},"), "the tail carries the override too")
    expect(has(block_of(source_text, "bubble_normal_1x"), "{UGStyleProp_borderColor, UGStyleKindColour, {.colour = 0x01296834u}, -1},"), "rgba(1, 41, 104, 0.204) packs with alpha 52")
    expect(has(block_of(source_text, "tailOutgoing_normal_1x"), "{UGStyleProp_width, UGStyleKindNumber, {.number = 6}, -1},"), "the tail width is 6 points")
    expect(has(block_of(source_text, "bubble_normal_1x"), "{UGStyleProp_borderRadius, UGStyleKindNumber, {.number = 10}, -1},"), "the bubble radius is 10 points")
end

local refusals = {
    {sheet("{a: tokens.b}", "{s: {color: tokens.a}}"), "tokens.b is not declared"},
    {sheet("{a: tokens.b, b: tokens.a}", "{s: {color: tokens.a}}"), "tokens.a is part of a cycle"},
    {sheet("{}", '{s: {colour: "#000000"}}'), "unknown property 'colour'"},
    {sheet("{}", "{s: {color: 5}}"), "color takes a colour"},
    {sheet("{}", "{s: {color: \"#12345\"}}"), "color takes a colour"},
    {sheet("{}", '{s: {fontWeight: "heavy"}}'), "fontWeight takes one of normal, bold"},
    {sheet("{}", "{s: {width: \"wide\"}}"), "width takes a number, a percentage or auto"},
    {sheet("{}", "{s: {capLeft: 6}}"), "capLeft needs backgroundImage"},
    {sheet("{}", '{s: {backgroundImage: "Plain", capLeft: 6, capInsets: {top: 1, left: 1, bottom: 1, right: 1}}}'), "capLeft and capInsets cannot both be set"},
    {sheet("{}", '{s: {backgroundImage: "Plain", capInsets: {top: 1}}}'), "capInsets needs left: a number"},
    {sheet("{}", '{s: {backgroundImage: "Nope"}}'), "backgroundImage 'Nope' has no asset"},
    {sheet("{n: {token: \"size\", overridable: true}, size: 10}", "{s: {width: tokens.n}}"), "only a colour token can be overridable"},
    {sheet("{t: {token: \"x\"}}", "{s: {color: tokens.t}}"), "tokens.t is an override"},
    {sheet("{}", "{s: {color: tokens.a.b}}"), "tokens.a.b is not a token"},
    {sheet("{}", '{s: {pressed: {pressed: {color: "#000000"}}}}'), "'pressed' is not nested here"},
    {sheet("{}", "{s: {}}"), "sets no property"},
}
for _, case in ipairs(refusals) do
    local text = errors_text(case[1])
    expect(has(text, case[2]), "refuses " .. case[2], text)
end

local _, count = errors_text(sheet("{}", '{s: {backgroundImage: "Nope", pressed: {color: "#000000"}}}')):gsub("has no asset", "")
expect(count == 1, "a missing asset is reported once, not once per variant", tostring(count))

io.write(string.format("styles self-test: %d checks, %d failures\n", checks, failures))
if failures > 0 then
    raise("styles self-test failed")
end

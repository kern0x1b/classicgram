local EXEMPT = "uigen/lint/neutral_names.lua"
local KIT_PREFIX = "UG"
local ENTRY_POINT = "main"

function names_app(word, rules)
    for _, prefix in ipairs(rules.prefixes) do
        if word == prefix or word:find(prefix .. "[%u%d_]") then
            return true
        end
    end
    local lower = word:lower()
    for _, text in ipairs(rules.words) do
        if lower:find(text, 1, true) ~= nil then
            return true
        end
    end
    return false
end

function global_names(line)
    local names = {}
    if not line:match("^[%a_]") or line:match("^static") or line:match("^typedef") then
        return names
    end
    local function add(name)
        if name and name ~= ENTRY_POINT then
            names[name] = true
        end
    end
    add(line:match("^[%a_][%w_ \t%*]*[ \t%*]([%a_][%w_]*)%s*%("))
    if line:find("const", 1, true) then
        add(line:match("^[^=;%(]*const[^=;%(]*[ \t%*]([%a_][%w_]*)%s*[=;]"))
    end
    return names
end

function app_names(source)
    local names = {}
    for _, pattern in ipairs({"**.h", "**.m"}) do
        local files = os.files(path.join(source, pattern))
        table.sort(files)
        for _, file in ipairs(files) do
            if not file:find("/Resources/", 1, true) then
                for line in io.lines(file) do
                    for name in pairs(global_names(line)) do
                        names[name] = true
                    end
                end
            end
        end
    end
    return names
end

function defined_in_app(word, app, rules)
    if app == nil then
        return false
    end
    if app[word] then
        return true
    end
    if word:sub(1, 2) == KIT_PREFIX and word:sub(3, 3):match("%u") then
        return app[rules.app_prefix .. word:sub(3)] == true
    end
    return false
end

function offences(name, text, app, rules)
    local found = {}
    local number = 0
    for line in (text .. "\n"):gmatch("([^\n]*)\n") do
        number = number + 1
        for word in line:gmatch("[%a_][%w_]*") do
            if names_app(word, rules) or defined_in_app(word, app, rules) then
                table.insert(found, name .. ":" .. number .. ": '" .. word .. "' names the app; uigen must not")
            end
        end
    end
    return found
end

function scan(library_root, app_source, rules)
    local found = {}
    local app = app_names(app_source)
    for _, pattern in ipairs({"**.h", "**.m", "**.lua"}) do
        local files = os.files(path.join(library_root, "uigen", pattern))
        table.sort(files)
        for _, file in ipairs(files) do
            local relative = path.relative(file, library_root)
            if relative ~= EXEMPT then
                local compared = app
                if file:match("%.lua$") then
                    compared = nil
                end
                for _, offence in ipairs(offences(relative, io.readfile(file), compared, rules)) do
                    table.insert(found, offence)
                end
            end
        end
    end
    for _, offence in ipairs(scan_text(library_root, rules)) do
        table.insert(found, offence)
    end
    return found
end

local TEXT_SUFFIXES = {".md", ".json", ".tsx", ".ts", ".tmpl", ".lua", ".h", ".m", ".swift", ".txt"}
local OUTSIDE_PATHS = {"../", "/Users/", "~/", "src/", "build/generated"}

local function is_text(file)
    for _, suffix in ipairs(TEXT_SUFFIXES) do
        if file:sub(-#suffix) == suffix then
            return true
        end
    end
    return false
end

function outside_paths(name, text)
    local found = {}
    local number = 0
    for line in (text .. "\n"):gmatch("([^\n]*)\n") do
        number = number + 1
        for _, fragment in ipairs(OUTSIDE_PATHS) do
            if line:find(fragment, 1, true) then
                table.insert(found, name .. ":" .. number .. ": '" .. fragment .. "' points outside library/; uigen reads nothing outside itself")
            end
        end
    end
    return found
end

function scan_text(library_root, rules)
    local found = {}
    local files = os.files(path.join(library_root, "**"))
    table.sort(files)
    for _, file in ipairs(files) do
        local relative = path.relative(file, library_root)
        if is_text(file) and relative ~= EXEMPT then
            local text = io.readfile(file)
            for _, offence in ipairs(offences(relative, text, nil, rules)) do
                table.insert(found, offence)
            end
            for _, offence in ipairs(outside_paths(relative, text)) do
                table.insert(found, offence)
            end
        end
    end
    return found
end

local function is_empty(table_value)
    for _ in pairs(table_value) do
        return false
    end
    return true
end

function self_test()
    local rules = {prefixes = {"AC", "AD"}, words = {"zephyr", "quartz"}, app_prefix = "AC"}
    local failures = 0
    local function expect(text, count, label, app)
        if #offences("case", text, app, rules) ~= count then
            failures = failures + 1
            io.write("FAIL " .. label .. "\n")
        end
    end
    local function expect_names(line, wanted, label)
        local names = global_names(line)
        if (names[wanted] == true) ~= (wanted ~= nil) or (wanted == nil and not is_empty(names)) then
            failures = failures + 1
            io.write("FAIL " .. label .. "\n")
        end
    end
    local app = {ACActionRowHeight = true, kContactRowHeight = true, ACTableScreen = true}
    expect("UGTableScreen UIButton DEBUGGING kUGTable UGtable", 0, "neutral names pass")
    expect("AC", 1, "a bare prefix is refused")
    expect("AD", 1, "a bare second prefix is refused")
    expect("ACTableScreen", 1, "a prefixed class is refused")
    expect("ADLib", 1, "a second prefix before a capital is refused")
    expect("kACTable", 1, "a prefix inside a static name is refused")
    expect("zephyr", 1, "a listed word is refused")
    expect("Quartz", 1, "a listed word is refused in any case")
    expect("ACA ACB", 2, "each offence on a line is counted")
    expect("UGActionRowHeight()", 1, "a kit name that renames an app function is refused", app)
    expect("kContactRowHeight", 1, "an app constant with no prefix is refused", app)
    expect("UGTableRow UGGroupedMetrics kUGTableScreenRowInset", 0, "kit names with no app twin pass", app)
    expect("UGTableScreen", 1, "a kit class whose app twin exists is refused", app)
    expect_names("CGFloat ACActionRowHeight(void) {", "ACActionRowHeight", "a function definition names its function")
    expect_names("const CGFloat kContactRowHeight = 51.0f;", "kContactRowHeight", "a constant definition names its constant")
    expect_names("extern const CGFloat kContactAvatarCorner;", "kContactAvatarCorner", "an extern constant names its constant")
    local function expect_outside(text, count, label)
        if #outside_paths("case", text) ~= count then
            failures = failures + 1
            io.write("FAIL " .. label .. "\n")
        end
    end
    expect_outside("the table kit draws rows", 0, "a plain sentence points nowhere")
    expect_outside("see ../other/file.lua", 1, "a parent path is refused")
    expect_outside("reads /Users/someone/project", 1, "an absolute home path is refused")
    expect_outside("the app's src/ folder", 1, "a path into the app's source is refused")
    expect_outside("output in build/generated/x", 1, "the app's generated folder is refused")
    expect_names("- (void)reloadRows {", nil, "a method is not a global")
    expect_names("static CGFloat ACHidden(void) {", nil, "a static function is not a global")
    expect_names("typedef NS_ENUM(NSInteger, ACRow) {", nil, "a typedef is not a global")
    expect_names("int main(int argc, char *argv[]) {", nil, "the C entry point names no app function")
    expect_names("\tif (ready) {", nil, "an indented statement is not a global")
    io.write(string.format("uigen neutral names self-test: %d failure(s)\n", failures))
    return failures
end

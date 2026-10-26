local textExtensions = {m = true, mm = true, h = true, c = true, lua = true, py = true, sh = true, plist = true, xib = true, storyboard = true, json = true, txt = true, md = true, strings = true}
local repository = path.absolute(path.join(os.scriptdir(), "..", ".."))
local minPrefix = 4
local objcRoot = "NSObject"
local objcSkip = {dealloc = true, copy = true, mutableCopy = true, copyWithZone = true, mutableCopyWithZone = true, encodeWithCoder = true, hash = true, isEqual = true, description = true, debugDescription = true, observeValueForKeyPath = true, forwardInvocation = true, methodSignatureForSelector = true, respondsToSelector = true, awakeFromNib = true}

local function scannedFiles()
    local files = {}
    local root = repository .. "/"
    for _, file in ipairs(os.files(path.join(root, "**"))) do
        local inside = file:sub(1, #root) == root and file:sub(#root + 1) or file
        if textExtensions[path.extension(file):sub(2)] and path.filename(file) ~= "Localizable.strings" and inside:sub(1, 6) ~= "build/" and inside:sub(1, 5) ~= ".git/" then
            table.insert(files, {name = inside, text = io.readfile(file)})
        end
    end
    return files
end

local function vocabulary(files)
    local vocab = {tokens = {}, family = {}, runtime = {}, fragments = {}}
    for _, file in ipairs(files) do
        local text = file.text
        for token in text:gmatch("[%w_%.@%%%-]+") do
            vocab.tokens[token] = true
            for index in token:gmatch("()[_%.]") do
                vocab.family[token:sub(1, index - 1)] = true
            end
        end
        for literal in text:gmatch('"([^"\n]*)"') do
            if literal:match("^[%w_%.%%@-]+$") and (literal:find("%", 1, true) or literal:match("[_%.]$")) then
                local stem = literal:match("^(.-)%%") or literal
                if #stem >= minPrefix then
                    vocab.runtime[stem] = true
                end
            end
            if literal:find("%", 1, true) and not literal:find(" ", 1, true) then
                for word in literal:gmatch("[%a_][%w_]+") do
                    if #word >= minPrefix then
                        vocab.fragments[word] = true
                    end
                end
            end
        end
        for stem in text:gmatch('=%s*@?"([%a_][%w_]+)"%s*;') do
            if #stem >= minPrefix then
                vocab.runtime[stem] = true
            end
        end
    end
    return vocab
end

local function referenced(vocab, name)
    if vocab.tokens[name] or vocab.family[name] then
        return true
    end
    for index in name:gmatch("()_") do
        if vocab.tokens[name:sub(1, index - 1)] then
            return true
        end
    end
    for stem in pairs(vocab.runtime) do
        if name:sub(1, #stem) == stem then
            return true
        end
    end
    for word in pairs(vocab.fragments) do
        if name:find(word, 1, true) then
            return true
        end
    end
    return false
end

local function keysOf(text)
    local keys = {}
    for key in text:gmatch('"([^"\n]+)"%s*=') do
        keys[key] = true
    end
    return keys
end

local function imageBase(file)
    return path.basename(file):gsub("%.%w+$", ""):gsub("@%dx.*$", ""):gsub("~%w+$", "")
end

local function resourceCandidates(files)
    local vocab = vocabulary(files)
    local keys = {}
    for _, file in ipairs(os.files(path.join(repository, "src", "Resources", "Localization", "*.lproj", "Localizable.strings"))) do
        for key in pairs(keysOf(io.readfile(file))) do
            keys[key] = true
        end
    end
    local keyCount, unusedKeys = 0, {}
    for key in pairs(keys) do
        keyCount = keyCount + 1
        if not referenced(vocab, key) then
            table.insert(unusedKeys, key)
        end
    end
    local seen, imageCount, unusedImages = {}, 0, {}
    for _, file in ipairs(os.files(path.join(repository, "src", "Resources", "images", "*"))) do
        local name = imageBase(file)
        if not seen[name] then
            seen[name] = true
            imageCount = imageCount + 1
            if not referenced(vocab, name) and not name:match("^LaunchImage") and not name:match("^Icon%-") then
                table.insert(unusedImages, name)
            end
        end
    end
    table.sort(unusedKeys)
    table.sort(unusedImages)
    return unusedKeys, unusedImages, keyCount, imageCount
end

local function occurrences(line, name)
    local _, count = line:gsub("%f[%w_]" .. name .. "%f[^%w_]", "")
    return count
end

local function rootOf(state, cls)
    local steps = 0
    while state.super[cls] and steps < 20 do
        cls, steps = state.super[cls], steps + 1
    end
    return cls
end

local function classify(line, state, scope)
    local sites = {}
    local function add(kind, name)
        if name then
            table.insert(sites, {kind = kind, name = name})
        end
    end
    local cls, rest = line:match("^%s*@interface%s+([%a_][%w_]*)(.*)$")
    if cls then
        scope.class = cls
        local super = rest:match("^%s*:%s*([%a_][%w_]*)")
        if super then
            state.super[cls] = super
        end
        add("class", super and cls)
        state.conforming[cls] = state.conforming[cls] or rest:find("<", 1, true) ~= nil
    end
    cls = line:match("^%s*@implementation%s+([%a_][%w_]*)")
    if cls then
        scope.class = cls
        add("class", cls)
    end
    if line:match("^%s*@protocol%s") then
        scope.protocol = true
    elseif line:match("^%s*@end") then
        scope.protocol, scope.class = false, nil
    end
    add("method", line:match("^%s*[-+]%s*%b()%s*([%a_][%w_]*)"))
    if line:match("^%s*@property%s") then
        add("property", line:match("([%a_][%w_]*)%s*;"))
    end
    local synthesized = line:match("^%s*@synthesize%s+([%a_][%w_]*)")
    add("property", synthesized)
    add("ivar", synthesized and "_" .. synthesized)
    if (line:find("%f[%w_]extern%s") or line:find("EXPORT%s") or line:find("EXTERN%s")) and line:match(";%s*$") then
        add("extern", line:match("([%a_][%w_]*)%s*;%s*$"))
    end
    local static = line:match("^static%s+[^(=;]-([%a_][%w_]*)%s*[%(=;]")
    add(static and "static" or "const", static or line:match("^%s*[%w_%s%*]*const%s+([%a_][%w_]*)%s*="))
    if line:match("enum%s*[%w_]*%s*{") or line:match("NS_ENUM%(") or line:match("NS_OPTIONS%(") then
        scope.enum = true
    end
    if scope.enum then
        add("enum", line:match("^%s*([%a_][%w_]*)%s*[=,}]") or line:match("^%s*([%a_][%w_]*)%s*$"))
        if line:find("}", 1, true) then
            scope.enum = false
        end
    end
    return sites
end

local function sourceFile(name)
    return name:match("^src/") and (name:match("%.[hmc]$") or name:match("%.mm$"))
end

local function symbolSites(files)
    local state = {super = {}, conforming = {}}
    local total, declared, sites = {}, {}, {}
    for _, file in ipairs(files) do
        local scope, number = {}, 0
        for line in (file.text .. "\n"):gmatch("(.-)\n") do
            number = number + 1
            for word in line:gmatch("[%a_][%w_]*") do
                total[word] = (total[word] or 0) + 1
            end
            if sourceFile(file.name) then
                for _, site in ipairs(classify(line, state, scope)) do
                    declared[site.name] = (declared[site.name] or 0) + occurrences(line, site.name)
                    if site.kind ~= "ivar" then
                        site.file, site.line, site.class, site.protocol = file.name, number, scope.class, scope.protocol
                        table.insert(sites, site)
                    end
                end
            end
        end
    end
    local function refs(name)
        return (total[name] or 0) - (declared[name] or 0)
    end
    local function eligible(site)
        if site.kind ~= "method" and site.kind ~= "property" then
            return true
        end
        return not site.protocol and site.class and not state.conforming[site.class] and rootOf(state, site.class) == objcRoot and not objcSkip[site.name] and not site.name:match("^init")
    end
    local found = {}
    for _, site in ipairs(sites) do
        local count = refs(site.name)
        if site.kind == "property" then
            count = count + refs("_" .. site.name)
        elseif site.kind == "method" and site.name:match("^set%u") then
            count = count + refs(site.name:sub(4, 4):lower() .. site.name:sub(5))
        end
        if count == 0 and eligible(site) then
            table.insert(found, string.format("%s %s %s:%d", site.kind, site.name, site.file, site.line))
        end
    end
    table.sort(found)
    return found
end

local function selftest()
    local vocab = vocabulary({{text = 'TGL(@"Chat.Send", @"Send"); NSString *s = [NSString stringWithFormat:@"Action%@", x];'}, {text = '[UIImage imageNamed:@"Logo_Pressed"]'}})
    local expected = {["Chat.Send"] = true, ["Chat.Send_1"] = true, ActionMenuArrow = true, Logo = true, ["Chat.Gone"] = false, Zz = false}
    for name, value in pairs(expected) do
        if referenced(vocab, name) ~= value then
            raise("referenced selftest failed: " .. name)
        end
    end
    local keys = keysOf('"A.B" = "x";\n"C.D" = "y";\n')
    if not keys["A.B"] or not keys["C.D"] or keys["x"] or imageBase("Bubble@2x.png") ~= "Bubble" or imageBase("Tail~ipad.png") ~= "Tail" then
        raise("keysOf or imageBase failed")
    end
    local found = table.concat(symbolSites({
        {name = "src/A.h", text = "@interface Foo : NSObject\n- (void)usedThing;\n- (void)deadThing;\n@property (nonatomic) int gone;\n@end\n"},
        {name = "src/A.m", text = "@implementation Foo\n- (void)usedThing {\n}\n- (void)deadThing {\n}\n- (void)caller {\n[self usedThing];\n}\n@end\n"},
    }), "\n")
    if not found:find("method deadThing", 1, true) or not found:find("method caller", 1, true) or not found:find("property gone", 1, true) or found:find("usedThing", 1, true) then
        raise("symbol selftest failed")
    end
    print("unused selftest: ok")
end

function main(command)
    if command == "selftest" then
        return selftest()
    end
    if command == "symbols" then
        return print(table.concat(symbolSites(scannedFiles()), "\n"))
    end
    if command ~= "resources" then
        raise("usage: xmake lua tools/unused/unused.lua selftest | symbols | resources")
    end
    local keys, images, keyCount, imageCount = resourceCandidates(scannedFiles())
    print(string.format("keys: %d unused of %d; images: %d unused of %d", #keys, keyCount, #images, imageCount))
    for _, key in ipairs(keys) do print("key " .. key) end
    for _, image in ipairs(images) do print("image " .. image) end
end

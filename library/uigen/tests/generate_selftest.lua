local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local generate = import("generator.generate", {rootdir = path.join(ROOT, "uigen")})

local checks, failures = 0, 0

local function expect(condition, label, detail)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        io.write("FAIL " .. label .. (detail and (": " .. detail) or "") .. "\n")
    end
end

local function refuses(label, fragment, action)
    local failure = nil
    try {
        function ()
            action()
        end,
        catch {
            function (errors)
                failure = tostring(errors)
            end
        }
    }
    expect(failure ~= nil and failure:find(fragment, 1, true) ~= nil, label, failure == nil and "accepted" or failure)
end

local work = os.tmpfile()
os.tryrm(work)
os.mkdir(work)

local function write_file(name, text)
    local file = path.join(work, name)
    io.writefile(file, text, {encoding = "binary"})
    return file
end

local presets = {settings_grouped_reload = {separator = "system", alignment = "system", link_highlight = "system", appear = "reload", untitled_header = 8, untitled_footer = 1, row_height = 44}}

local defaults = generate.settings_for(work, nil, {})
expect(defaults.prefix == "UG" and defaults.generator == "objc", "the defaults come from schema/options.json")
expect(defaults.output_dir == path.join(work, "generated"), "a relative output is taken from the root")
expect(defaults.template_override == nil, "without templateDir there is no override directory")

refuses("an unknown key in the config file is refused", "has no option 'bogus'", function ()
    generate.settings_for(work, write_file("bogus.json", '{"bogus": 1}'), {})
end)
refuses("a string option takes a string", "'prefix' is a string", function ()
    generate.settings_for(work, write_file("badtype.json", '{"prefix": 3}'), {})
end)
refuses("generator is one of the template sets", "'generator' is one of objc, swift", function ()
    generate.settings_for(work, write_file("badgen.json", '{"generator": "kotlin"}'), {})
end)
refuses("a type mapping maps strings to strings", "'typeMappings' maps strings to strings", function ()
    generate.settings_for(work, write_file("badmap.json", '{"typeMappings": {"text": 1}}'), {})
end)
refuses("a missing config file is refused", "does not exist", function ()
    generate.settings_for(work, path.join(work, "missing.json"), {})
end)
refuses("an override names a schema option", "no option 'bogus'", function ()
    generate.settings_for(work, nil, {bogus = 1})
end)

local config = write_file("app.json", '{"prefix": "XX", "output": "out"}')
expect(generate.settings_for(work, config, {}).prefix == "XX", "the config file sets the options it names")
local flagged = generate.settings_for(work, config, {prefix = "XX"})
expect(flagged.prefix == "XX" and flagged.output_dir == path.join(work, "out"), "a flag overrides the config file")
expect(generate.settings_for(work, nil, {output = path.join(work, "absolute")}).output_dir == path.join(work, "absolute"), "an absolute output is kept as it is")

local help = generate.config_help()
expect(help:find("typeMappings", 1, true) ~= nil and help:find("--out", 1, true) ~= nil, "config-help lists every option and its flag")

local screens = path.join(work, "screens", "examples")
os.mkdir(screens)
io.writefile(path.join(screens, "venue.tsx"), io.readfile(path.join(ROOT, "uigen", "tests", "fixtures", "venue.tsx"), {encoding = "binary"}), {encoding = "binary"})
io.writefile(path.join(screens, "photo_chooser.tsx"), io.readfile(path.join(ROOT, "uigen", "tests", "fixtures", "photo_chooser.tsx"), {encoding = "binary"}), {encoding = "binary"})
io.writefile(path.join(work, "plugins.json"), io.readfile(path.join(ROOT, "uigen", "tests", "fixtures", "plugins_header.json"), {encoding = "binary"}), {encoding = "binary"})

local named = path.join(work, "out-named")
generate.generate(generate.settings_for(work, nil, {output = named, prefix = "XX", fidelity = presets, plugins = "plugins.json", nameMappings = {venue = "Lounge"}}))
expect(os.isfile(path.join(named, "XXLoungeController.m")), "a name mapping names the generated classes")
expect(not os.isfile(path.join(named, "XXVenueController.m")), "the CamelCase name of the stem is not used when a name is mapped")
expect(io.readfile(path.join(named, "XXLoungeBridge.h"), {encoding = "binary"}):find("UIKit", 1, true) == nil, "a bridge without an image delegate keeps its imports unchanged")

local picked = path.join(work, "out-picked")
generate.generate(generate.settings_for(work, nil, {output = picked, prefix = "XX", fidelity = presets, plugins = "plugins.json"}))
local picked_bridge = io.readfile(path.join(picked, "XXPhotoChooserBridge.h"), {encoding = "binary"})
expect(picked_bridge:find("#import <UIKit/UIKit.h>", 1, true) ~= nil, "an image delegate makes the generated bridge header import UIKit")
expect(picked_bridge:find("- (void)photoPicked:(UIImage *)image;", 1, true) ~= nil, "the image delegate is declared where UIKit is in scope")

local typed = path.join(work, "out-typed")
generate.generate(generate.settings_for(work, nil, {output = typed, prefix = "XX", fidelity = presets, plugins = "plugins.json", nameMappings = {venue = "Lounge"}, typeMappings = {text = "NSMutableString *"}}))
expect(io.readfile(path.join(typed, "XXLoungeContent.h"), {encoding = "binary"}):find("NSMutableString *addressText", 1, true) ~= nil, "a type mapping changes the declared type")

os.mkdir(path.join(work, "my-templates"))
io.writefile(path.join(work, "my-templates", "content.m.tmpl"), "replaced {{name}}\n", {encoding = "binary"})
local overridden = path.join(work, "out-override")
generate.generate(generate.settings_for(work, nil, {output = overridden, prefix = "XX", fidelity = presets, plugins = "plugins.json", nameMappings = {venue = "Lounge"}, templateDir = "my-templates"}))
expect(io.readfile(path.join(overridden, "XXLoungeContent.m"), {encoding = "binary"}) == "replaced XXLounge\n", "a template override in templateDir replaces that template")
expect(io.readfile(path.join(overridden, "XXLoungeContent.h"), {encoding = "binary"}):find("@interface XXLoungeContent", 1, true) ~= nil, "the other templates come from the template set")

refuses("a type mapping names a spec type", "typeMappings has no spec type 'float'", function ()
    generate.generate(generate.settings_for(work, nil, {output = path.join(work, "out-bad"), fidelity = presets, typeMappings = {float = "CGFloat"}}))
end)

os.tryrm(work)

io.write(string.format("uigen generate self-test: %d check(s), %d failure(s)\n", checks, failures))
if failures > 0 then
    raise("%s", "uigen generate self-test failed")
end

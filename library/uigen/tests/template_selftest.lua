local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local engine = import("template.engine", {rootdir = path.join(ROOT, "uigen")})
local templates = import("generator.template_render", {rootdir = path.join(ROOT, "uigen")})

local checks, failures = 0, 0

local function expect(condition, label, detail)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        io.write("FAIL " .. label .. (detail and (": " .. detail) or "") .. "\n")
    end
end

local function attempt(action)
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
    return failure
end

local function renders(text, data, expected, label, loader)
    local result = nil
    local failure = attempt(function ()
        result = engine.render(text, data, loader, "t.tmpl")
    end)
    expect(failure == nil and result == expected, label, failure or ("got " .. string.format("%q", tostring(result))))
end

local function refuses(text, data, fragment, label, loader)
    local failure = attempt(function ()
        engine.render(text, data, loader, "t.tmpl")
    end)
    expect(failure ~= nil and failure:find(fragment, 1, true) ~= nil, label, failure == nil and "rendered" or failure)
end

renders("a\nb\n", {}, "a\nb\n", "plain text passes through")
renders("Hi {{name}}!", {name = "x"}, "Hi x!", "a string variable is written")
renders("n={{n}}", {n = 3}, "n=3", "a number variable is written as text")
renders("{{v}}", {v = "<&>\"'"}, "<&>\"'", "variables are written raw, without escaping")
renders("{{#items}}- {{.}}\n{{/items}}", {items = {"a", "b"}}, "- a\n- b\n", "a dot names each element of a scalar list")
renders("x\n{{#on}}\ny\n{{/on}}\nz\n", {on = true}, "x\ny\nz\n", "a true section keeps its body and drops its tag lines")
renders("x\n{{#on}}\ny\n{{/on}}\nz\n", {on = false}, "x\nz\n", "a false section drops its body")
renders("{{^items}}none\n{{/items}}", {items = {}}, "none\n", "an inverted section renders for an empty list")
renders("{{^items}}none\n{{/items}}", {items = {"a"}}, "", "an inverted section stays out of a non-empty list")
renders("{{#rows}}{{title}}-{{#cells}}{{title}}/{{user}}{{/cells}}\n{{/rows}}", {user = "u", rows = {{title = "r1", cells = {{title = "c1"}}}}}, "r1-c1/u\n", "names resolve from the innermost frame outward")
renders("list:\n  {{> part}}\nend\n", {}, "list:\n  a\n  b\nend\n", "a standalone partial takes the indent of its line", function (name)
    if name == "part" then
        return "a\nb\n", "part.tmpl"
    end
    return nil
end)

refuses("{{nope}}", {}, "missing value 'nope' at line 1", "a missing value is named with its line")
refuses("{{nope}}", {}, "t.tmpl", "an error names the template")
refuses("a\n{{missing}}", {}, "at line 2", "an error counts lines from one")
refuses("{{#a}}x", {a = true}, "section 'a' opened at line 1 is not closed", "an unclosed section is refused")
refuses("{{#a}}{{/b}}", {a = true}, "closing tag 'b' at line 1 does not match 'a'", "a mismatched close is refused")
refuses("{{/a}}", {}, "closing tag 'a' at line 1 has no open section", "a close without an open is refused")
refuses("x {{y", {}, "unclosed tag at line 1", "an unclosed tag is refused")
refuses("{{ }}", {}, "empty tag at line 1", "an empty tag is refused")
refuses("{{a-b}}", {}, "tag name 'a-b' is not an identifier", "a name with a dash is refused")
refuses("{{#.}}x{{/.}}", {}, "'.' takes no section", "a dot with a section is refused")
refuses("{{a}}", {a = {"x"}}, "'a' at line 1 is not a string or a number", "a list is not written as a variable")
refuses("{{#a}}x{{/a}}", {a = "s"}, "section 'a' at line 1 is not a boolean or a list", "a string is not a section")
refuses("a\n{{!note}}b\n", {}, "tag name '!note' is not an identifier at line 2", "the syntax has no comments")
renders("{{#a}}x{{/a}}", {a = true}, "x", "a true section renders its body")
refuses("{{> part}}", {}, "partial 'part' at line 1 is not in the template chain", "a partial the loader does not know is refused", function ()
    return nil
end)

local override = path.join(os.tmpdir(), "uigen-template-selftest")
os.tryrm(override)
os.mkdir(override)
io.writefile(path.join(override, "content.m.tmpl"), "replaced {{name}}\n", {encoding = "binary"})
local set = path.join(ROOT, "uigen", "templates", "objc", "screen")
templates.configure(set, override)
expect(templates.file("content.m", {name = "UGX"}) == "replaced UGX\n", "an override file replaces the template of the same name")
expect(templates.file("content.h", {name = "UGX", properties = {}}):find("@interface UGXContent", 1, true) ~= nil, "a template without an override comes from the set")
expect(templates.fragment("content.m", {name = "UGX"}) == "replaced UGX", "a fragment drops the final newline")
templates.configure(set, nil)
expect(templates.file("content.m", {name = "UGX"}):find("@implementation UGXContent", 1, true) ~= nil, "without an override the set is used")
os.tryrm(override)

io.write(string.format("uigen template self-test: %d check(s), %d failure(s)\n", checks, failures))
if failures > 0 then
    raise("%s", "uigen template self-test failed")
end

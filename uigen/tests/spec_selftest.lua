local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local reader = import("spec.reader", {rootdir = path.join(ROOT, "uigen")})

local checks, failures = 0, 0

local function expect(condition, label, detail)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        io.write("FAIL " .. label .. (detail and (": " .. detail) or "") .. "\n")
    end
end

local function attempt(fn, first, second)
    local result, failure
    try {
        function () result = fn(first, second) end,
        catch {
            function (err) failure = tostring(err or "failed") end
        }
    }
    if failure then
        return false, failure
    end
    return true, result
end

local function wrap(tree)
    return 'export const contract: ScreenContract = {content: {}};\nexport default ' .. tree .. ';\n'
end

local function refused(source, fragment, label)
    local ok, message = attempt(reader.parse_module, source, "case.tsx")
    expect(not ok and tostring(message):find(fragment, 1, true) ~= nil, label, ok and "accepted" or tostring(message))
end

local function parsed(source, label)
    local ok, result = attempt(reader.parse_module, source, "case.tsx")
    expect(ok, label, ok and nil or tostring(result))
    return ok and result or nil
end

local fixture = parsed(io.readfile(path.join(ROOT, "uigen", "tests", "fixtures", "business_location.tsx")), "the business location fixture is in the subset")
if fixture then
    expect(fixture.root.name == "Screen", "the fixture's root is a Screen")
    expect(#fixture.root.children == 3, "the fixture's root has three sections", tostring(#fixture.root.children))
    expect(#fixture.imports == 3, "the fixture has three imports")
    expect(fixture.contract.kind == "object", "the fixture's contract is an object literal")
    local field = fixture.root.children[1].children[1]
    local value = field.attributes[1]
    expect(field.name == "TextInput" and value.name == "value" and value.value.kind == "path", "a binding attribute is a path")
    expect(value.value.text == "dto.addressText", "a path keeps its text", value.value.text)
    local destructive = fixture.root.children[3].children[1].attributes[2]
    expect(destructive.name == "destructive" and destructive.value.shorthand, "boolean shorthand is true")
end

refused(wrap('<Cell onPress={() => 1} />'), "arrow function is not in the spec subset", "an arrow function is refused")
refused(wrap('<Text>{`x`}</Text>'), "template string is not in the spec subset", "a template string is refused")
refused(wrap('<Cell {...dto} />'), "spread attributes are not in the spec subset", "a spread attribute is refused")
refused(wrap('<Cell value={dto.a ? true : false} />'), "conditional (? :) is not in the spec subset", "a conditional is refused")
refused(wrap('<Cell value={dto.a && dto.b} />'), "&& is not in the spec subset", "a logical and is refused")
refused(wrap('<Cell value={dto.a || dto.b} />'), "|| is not in the spec subset", "a logical or is refused")
refused(wrap('<Cell value={dto.a()} />'), "call expression is not in the spec subset", "a call is refused")
refused(wrap('<FlatList data={dto.items.map(x)} />'), "call expression is not in the spec subset", "a map call is refused")
refused(wrap('<Cell value={dto.a + 1} />'), "arithmetic is not in the spec subset", "arithmetic is refused")
refused(wrap('<Cell value={dto.a === 1} />'), "comparison is not in the spec subset", "a comparison is refused")
refused(wrap('<Cell value={dto.a.length.x[0]} />'), "computed member access is not in the spec subset", "a computed access is refused")
refused(wrap('<><Cell /></>'), "fragments are not in the spec subset", "a fragment is refused")
refused(wrap('<Section><Cell /></Sectoin>'), "closing tag </Sectoin> does not match <Section>", "a mismatched closing tag is refused")
refused(wrap('<Cell title="a" title="b" />'), "duplicate attribute 'title'", "a duplicate attribute is refused")
refused(wrap('<Cell value={foo.bar} />'), "unknown binding 'foo'", "an unknown binding root is refused")
refused(wrap('<Cell title="a" // note\n />'), "comments are not in the spec subset", "a comment is refused")
refused(wrap('<Cell value={} />'), "empty expression is not in the spec subset", "an empty expression is refused")
refused(wrap('<Foo.Bar />'), "member element names are not in the spec subset", "a member element name is refused")
refused(wrap('<a:b />'), "namespaced element names are not in the spec subset", "a namespaced element name is refused")
refused(wrap('<Cell value=<Cell /> />'), "JSX as an attribute value is not in the spec subset", "JSX as an attribute value is refused")
refused(wrap('<Cell value={<Cell />} />'), "JSX inside an expression is not in the spec subset", "JSX inside an expression is refused")
refused('export const contract: ScreenContract = {content: {}};\nexport default <Cell title="a"', "unterminated element <Cell>", "an unterminated element is refused")
refused(wrap('<Section><Cell />'), "unterminated element <Section>", "an unclosed element is refused")
refused('const x = 1;\nexport const contract: ScreenContract = {content: {}};\nexport default <Screen />;\n', "top-level 'const' is not in the spec subset", "a top-level statement is refused")
refused('export const contract: ScreenContract = {content: {a: text}};\nexport default <Screen />;\n', "'text' is not a literal here", "an identifier in the contract is refused")
refused('export const contract: ScreenContract = {content: {a: "text", a: "bool"}};\nexport default <Screen />;\n', "duplicate key 'a'", "a duplicate key is refused")
refused('export const contract: ScreenContract = {content: {a}};\nexport default <Screen />;\n', "shorthand properties are not in the spec subset", "a shorthand property is refused")
refused('export const contract: ScreenContract = {content: {...x}};\nexport default <Screen />;\n', "spread is not in the spec subset", "a spread in an object is refused")
refused('export const contract: ScreenContract = {content: {}};\n', "missing 'export default' element", "a module without a default export is refused")
refused('export default <Screen />;\n', "missing 'export const contract'", "a module without a contract is refused")
refused('import {Screen as S} from "uigen";\nexport const contract: ScreenContract = {content: {}};\nexport default <Screen />;\n', "renamed imports are not in the spec subset", "a renamed import is refused")
refused('import Screen from "uigen";\nexport const contract: ScreenContract = {content: {}};\nexport default <Screen />;\n', "default imports are not in the spec subset", "a default import is refused")
refused('export const contract: ScreenContract = {content: {}};\nexport default <Screen />;\nexport const other = 1;\n', "only one constant, named contract, is in the spec subset", "a second exported constant is refused")
refused('export const contract: ScreenContract = {content: {}};\n\n<Cell value={() => 1} />\n', "top-level '<'", "a top-level element is refused")
refused('export const contract: ScreenContract = {content: {}};\nexport default <Screen>\n  <Cell value={() => 1} />\n</Screen>;\n', "arrow function is not in the spec subset", "an arrow function in a child attribute is named")

local okLine, lineMessage = attempt(reader.parse_module, 'export const contract: ScreenContract = {content: {}};\nexport default <Screen>\n  <Cell value={() => 1} />\n</Screen>;\n', "case.tsx")
expect(not okLine and tostring(lineMessage):find("^case%.tsx:3:%d+: arrow function") ~= nil, "a refusal names line 3, column", tostring(lineMessage))

local text = parsed(wrap('<Text>Hello</Text>'), "text children parse")
if text then
    expect(text.root.children[1].kind == "text" and text.root.children[1].value == "Hello", "a text child keeps its value")
end

local accepted = parsed('export const contract: ScreenContract = {content: {a: "text",}, items: [1, -2.5, "x",],};\nexport default <Screen />;\n', "trailing commas and negative numbers are accepted")
if accepted then
    local plainContract = reader.plain(accepted.contract)
    expect(plainContract.content.a == "text", "a plain contract keeps strings")
    expect(plainContract.items[2] == -2.5, "a plain contract keeps negative numbers")
end

local literal = reader.parse_literal('{"kinds": {"Cell": {"props": {"title": "text"}}}, "n": -1}', "catalog.json")
local plainLiteral = reader.plain(literal)
expect(plainLiteral.kinds.Cell.props.title == "text" and plainLiteral.n == -1, "a JSON literal reads as a plain table")
local okTrailing, trailing = attempt(reader.parse_literal, '{"a": 1} x', "catalog.json")
expect(not okTrailing and tostring(trailing):find("unexpected 'x' after the value", 1, true) ~= nil, "text after a JSON value is refused", tostring(trailing))
local okDuplicate, duplicate = attempt(reader.parse_literal, '{"a": 1, "a": 2}', "catalog.json")
expect(not okDuplicate and tostring(duplicate):find("duplicate key 'a'", 1, true) ~= nil, "a duplicate JSON key is refused", tostring(duplicate))

io.write(string.format("uigen spec self-test: %d check(s), %d failure(s)\n", checks, failures))
if failures > 0 then
    raise("%s", "uigen spec self-test failed")
end

import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local DONE_ON_LEFT = [[leftItem=\{\{title: \{key: "Common\.Done"\}]]
local RUNTIME = "library/uigen/runtime/UGTableScreenController.m"
local DONE_LEFT_IN_RUNTIME = [[closesWithDone && self\.screen\.leftBarItems\.count == 0]]

local function spec_offenders(file, text)
    return tree.hits(file, text, DONE_ON_LEFT,
        "puts a Done dismiss on the left of a modal bar; a modal screen takes its completion on the right, with Cancel on the left (HIG p. 171)")
end

local function runtime_offenders(file, text)
    if not file:match(RUNTIME .. "$") then return {} end
    return tree.hits(file, text, DONE_LEFT_IN_RUNTIME,
        "the runtime places closesWithDone's Done on the left of a modal bar; it belongs on the right (HIG p. 171)")
end

local function offenders_in(file, text)
    local found = spec_offenders(file, text)
    for _, hit in ipairs(runtime_offenders(file, text)) do found[#found + 1] = hit end
    return found
end

function self_test()
    local spec = "screens/settings/frozen_account.tsx"
    tree.ensure(#spec_offenders(spec,
        '    leftItem={{title: {key: "Common.Done"}, onPress: {dismiss: true}, bold: true}}>\n') == 1,
        "a Done on the left of a spec screen must be reported")
    tree.ensure(#spec_offenders(spec,
        '    rightItem={{title: {key: "Common.Done"}, onPress: {dismiss: true}, bold: true}}>\n') == 0,
        "a Done on the right of a spec screen passes")
    tree.ensure(#spec_offenders(spec,
        '    leftItem={{title: {key: "Common.Cancel"}, onPress: {dismiss: true}}}>\n') == 0,
        "a Cancel on the left passes")
    tree.ensure(#runtime_offenders(RUNTIME,
        "\tif (self.screen.closesWithDone && self.screen.leftBarItems.count == 0)\n") == 1,
        "the runtime placing Done on the left must be reported")
    tree.ensure(#runtime_offenders(RUNTIME,
        "\tif (self.screen.closesWithDone)\n\t\t[right insertObject:done atIndex:0];\n") == 0,
        "the runtime placing Done on the right passes")
    tree.ensure(#runtime_offenders("src/Other.m",
        "\tif (self.screen.closesWithDone && self.screen.leftBarItems.count == 0)\n") == 0,
        "the runtime rule applies only to the runtime file")
end

function main(args)
    local root = tree.root_argument(args)
    local found = {}
    for _, spec in ipairs(tree.walk(path.join(root, "screens"), {".tsx"}, {})) do
        table.join2(found, spec_offenders(spec, tree.read(spec)))
    end
    for _, file in ipairs(tree.walk(path.join(root, "library"), {".m"}, {})) do
        table.join2(found, runtime_offenders(file, tree.read(file)))
    end
    return tree.report("lint-modal-done-side", found,
        "a modal bar keeps its Done on the right; no spec or runtime puts it on the left",
        "%d modal Done placement(s) on the left")
end

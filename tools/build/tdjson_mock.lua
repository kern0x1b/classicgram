local gen = import("tools.build.generate", {rootdir = os.projectdir()})

local mock_demo_files = {
    "TGDemoScenario.m",
    "tg_demo_responder.m",
    "tg_demo_typed.m",
    "tg_demo_catalog.m",
}

function configure(target)
    local generated = gen.demo()
    for _, name in ipairs(mock_demo_files) do
        target:add("files", path.join(generated, name))
    end
    target:add("includedirs", generated)
end

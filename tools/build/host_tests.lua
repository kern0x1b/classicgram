local gen = import("tools.build.generate", {rootdir = os.projectdir()})

local host_screen_files = {
    "TGCloseFriendsContent.m",
    "TGChatLinksContent.m",
    "TGBotSearchContent.m",
    "TGDirectMessagesSettingsContent.m",
    "TGAgeVerificationContent.m",
    "TGPasscodeContent.m",
    "TGPasscodeController.m",
    "TGFrozenAccountContent.m",
    "TGFrozenAccountController.m",
    "TGDeviceContent.m",
    "TGDeviceController.m",
    "TGDeviceListBridge.m",
    "TGDeviceModels.m",
}

local host_service_facades = {
    "TGContactsService+Facade.m",
    "TGLoginService+Facade.m",
    "TGStickerCatalogService+Facade.m",
    "TGStoryService+Facade.m",
}

local host_runtime_files = {
    "TGGroupedMetrics.m",
    "TGHexColour.m",
    "TGSegmentedMetrics.m",
    "TGTableBarItem.m",
    "TGTableFormat.m",
    "TGTableKit.m",
    "TGTableOption.m",
    "TGTableReloadCoalescer.m",
    "TGTableRow.m",
    "TGTableScreen.m",
    "TGTableScreenLayout.m",
    "TGTableSection.m",
}

local host_demo_files = {
    "TGDemoScenario.m",
    "MANIFEST.m",
    "tg_demo_responder.m",
    "tg_demo_contract_cases.m",
    "tg_demo_typed.m",
    "tg_demo_catalog.m",
}

function configure(target, webp)
    if not webp then
        raise("host-tests need libwebp for the WebP cover decode cases")
    end
    local root = os.projectdir()
    local tdlib = gen.tdlib()
    target:add("files", path.join(tdlib.headers, "*.m"))
    target:add("files", path.join(tdlib.senders, "*.m"))
    target:add("includedirs", tdlib.headers)
    target:add("includedirs", tdlib.senders)
    target:add("files", path.join(tdlib.fixtures, "*.m"))
    target:add("includedirs", tdlib.fixtures)
    local uigen_screens = gen.uigen_host()
    for _, name in ipairs(host_screen_files) do
        target:add("files", path.join(uigen_screens, name))
    end
    target:add("includedirs", uigen_screens)
    target:add("includedirs", path.join(root, "src", "Screens", "Settings"))
    target:add("includedirs", path.join(root, "src", "Screens", "Stars"))
    target:add("includedirs", path.join(root, "src", "Services"))
    local services = gen.services()
    for _, name in ipairs(host_service_facades) do
        target:add("files", path.join(services, name))
    end
    target:add("includedirs", services)
    local gallery = gen.gallery()
    target:add("files", path.join(gallery, "*.m"))
    target:add("includedirs", gallery)
    target:add("includedirs", gen.variants())
    local notifications = gen.notifications()
    target:add("files", path.join(notifications, "*.m"))
    target:add("includedirs", notifications)
    target:add("includedirs", gen.strings())
    local localization = gen.localization()
    local chat_events = gen.chat_events()
    target:add("files", path.join(chat_events, "*.m"))
    target:add("includedirs", chat_events)
    local preferences = gen.preferences()
    target:add("files", path.join(preferences, "*.m"))
    target:add("includedirs", preferences)
    os.cp(path.join(localization, "*.lproj"), target:targetdir())
    local home = path.absolute(path.join(target:targetdir(), "home"))
    os.mkdir(path.join(home, "Library", "Caches"))
    target:add("runenvs", "HOME", home)
    local replay = gen.update_replay()
    target:add("files", path.join(replay, "*.m"))
    target:add("includedirs", replay, path.join(root, "tests", "update_replay"))
    local demo = gen.demo()
    for _, name in ipairs(host_demo_files) do
        target:add("files", path.join(demo, name))
    end
    target:add("files", path.join(root, "tools", "tdlib", "fake", "runtime", "tg_demo_query.m"))
    target:add("includedirs", path.join(root, "demo", "mock"), path.join(root, "tools", "tdlib", "fake", "runtime"), demo, path.join(root, "tests", "demo"))
    target:add("defines", 'TG_DEMO_MEDIA_DIRECTORY="' .. path.join(demo, "media") .. '"')
    local chat_rows = gen.chat_rows()
    target:add("files", path.join(chat_rows, "*.m"))
    target:add("includedirs", chat_rows, path.join(root, "tests", "chat_rows"))
    local roundtrip = gen.notification_catalog()
    target:add("files", path.join(roundtrip, "*.m"))
    target:add("includedirs", roundtrip)
    local uigen = gen.uigen_runtime()
    for _, name in ipairs(host_runtime_files) do
        target:add("files", path.join(uigen, name))
    end
    target:add("includedirs", uigen)
    target:add("linkdirs", table.unpack(webp.linkdirs))
    target:add("links", table.unpack(webp.links))
    target:add("includedirs", table.unpack(webp.includedirs))
    target:add("defines", 'TG_WEBP_FIXTURE_DIR="' .. path.join(root, "tests", "webp_cover_decode", "fixtures") .. '"')
end

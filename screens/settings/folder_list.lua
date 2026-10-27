function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "ChatListFolderSettings.Title"},
        editable = true,
        sections = {
            {
                id = "folders",
                dynamic = "folderRows",
                reorder = "moveFrom:to:",
            },
            {
                id = "actions",
                dynamic = "actionRows",
                footer = {source = "listFooter"},
            },
            {
                id = "recommended",
                header = {key = "ChatListFolder.RecommendedSectionTitle"},
                dynamic = "recommendedRows",
                visible = "hasRecommended",
            },
        },
    }
end

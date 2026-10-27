function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "screenTitle"},
        right = {title = {key = "Common.Done"}, action = "saveDraft", enabled = "canSave"},
        sections = {
            {
                id = "details",
                visible = "draftLoaded",
                dynamic = "detailRows",
            },
            {
                id = "include",
                visible = "draftLoaded",
                dynamic = "includeRows",
                footer = {key = "ChatListFolder.IncludeSectionInfo"},
            },
            {
                id = "exclude",
                visible = "draftLoaded",
                dynamic = "excludeRows",
                footer = {key = "ChatListFolder.ExcludeSectionInfo"},
            },
            {
                id = "invite",
                visible = "showsFolderSections",
                dynamic = "inviteRows",
                footer = {key = "ChatListFolder.InviteLinksSectionInfo"},
            },
            {
                id = "delete",
                visible = "showsFolderSections",
                dynamic = "deleteRows",
            },
        },
    }
end

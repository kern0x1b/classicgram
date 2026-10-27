function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Settings.AppLanguage"},
        sections = {
            {
                id = "translation",
                header = {key = "Translate.Languages.Translation"},
                footer = {key = "Localization.InterfaceFooter"},
                rows = {
                    {id = "show_translate", kind = "switch", title = {key = "Localization.ShowTranslate"},
                        on = "showsTranslateButton", action = "setShowsTranslateButton:"},
                },
            },
            {
                id = "languages",
                header = {key = "Localization.InterfaceLanguage"},
                footer = {key = "Localization.InterfaceFooter"},
                dynamic = "languageRows",
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "loadFailedNotice",
                    failed_text = {key = "Localization.ListLoadFailed"},
                    empty_text = {key = "Localization.NoLanguagesAvailable"},
                },
            },
        },
    }
end

function facade()
    return {
        {"tdGetStorageStatisticsFastWithCompletion:", as = "storageStatisticsFastWithCompletion:"},
        {"tdGetStorageStatisticsWithChatLimit:completion:", as = "storageStatisticsWithChatLimit:completion:"},
        "titlesForChatIds:completion:",
        "downloadTotalsWithCompletion:",
        "cachePolicy",
        "setCachePolicy:",
        "applyCachePolicyMaxBytes:ttlSeconds:excludedChatIds:completion:",
        "applyPersistedCachePolicyWithCompletion:",
        "clearCacheCategories:completion:",
        "clearAllCacheWithCompletion:",
        "clearCacheForChat:completion:",
        {"tdToggleAllDownloadsArePausedWithArePaused:completion:", as = "setAllDownloadsPaused:", pin = {completion = "nil"}},
        "downloadsWithQuery:onlyActive:onlyCompleted:offset:limit:completion:",
        "suggestedFileNameForFile:inDirectory:completion:",
        {"tdRemoveAllFilesFromDownloadsWithOnlyActive:onlyCompleted:deleteFromCache:completion:", as = "clearDownloadsOnlyActive:onlyCompleted:deleteFromCache:", pin = {completion = "nil"}},
        {"tdToggleDownloadIsPausedWithFileId:isPaused:completion:", as = "setDownloadPaused:forFile:", pin = {completion = "nil"}},
        {"tdCancelDownloadFileWithFileId:onlyIfPending:completion:", as = "cancelDownloadFile:onlyIfPending:", pin = {completion = "nil"}},
        {"tdRemoveFileFromDownloadsWithFileId:deleteFromCache:completion:", as = "removeFileFromDownloads:deleteFromCache:", pin = {completion = "nil"}},
        {"tdDeleteFileWithFileId:completion:", as = "deleteCachedFile:", pin = {completion = "nil"}},
    }
end

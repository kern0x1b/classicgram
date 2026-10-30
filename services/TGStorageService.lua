function facade()
    return {
        "storageStatisticsFastWithCompletion:",
        "storageStatisticsWithChatLimit:completion:",
        "titlesForChatIds:completion:",
        "downloadTotalsWithCompletion:",
        "cachePolicy",
        "setCachePolicy:",
        "applyCachePolicyMaxBytes:ttlSeconds:excludedChatIds:completion:",
        "applyPersistedCachePolicyWithCompletion:",
        "clearCacheCategories:completion:",
        "clearAllCacheWithCompletion:",
        "clearCacheForChat:completion:",
        "setAllDownloadsPaused:",
        "downloadsWithQuery:onlyActive:onlyCompleted:offset:limit:completion:",
        "suggestedFileNameForFile:inDirectory:completion:",
        "clearDownloadsOnlyActive:onlyCompleted:deleteFromCache:",
        "setDownloadPaused:forFile:",
        "cancelDownloadFile:onlyIfPending:",
        "removeFileFromDownloads:deleteFromCache:",
        "deleteCachedFile:",
    }
end

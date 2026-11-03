function facade()
    return {
        "downloadFile:completion:",
        {"tdCancelDownloadFileWithFileId:onlyIfPending:completion:", as = "cancelDownloadOfFile:onlyIfPending:", pin = {completion = "nil"}},
        "reportAudioListened:durationSeconds:",
        "fileInfo:completion:",
        "resolveRemoteFileId:type:completion:",
        "startDownloadingFile:priority:completion:",
        "downloadedPrefixSizeForFile:offset:completion:",
        {"tdGetFileExtensionWithMimeType:completion:", as = "fileExtensionForMimeType:completion:"},
        {"tdSearchFileDownloadsWithQuery:onlyActive:onlyCompleted:offset:limit:completion:", as = "searchDownloadsWithQuery:onlyActive:onlyCompleted:offset:limit:completion:"},
        "readFile:offset:count:completion:",
        "streamFile:offset:count:completion:",
        "minithumbnailData:",
    }
end

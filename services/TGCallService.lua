function facade()
    return {
        "clearCallHistoryForEveryone:completion:",
        "callHistoryOnlyMissed:offset:limit:completion:",
        "rateCallId:rating:comment:problems:completion:",
        "sendCallDebugInformation:forCallId:completion:",
        "groupCallInfo:completion:",
        {"tdSendCallSignalingDataWithCallId:data:completion:", as = "sendCallSignalingDataWithCallId:data:completion:"},
    }
end

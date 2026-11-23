function facade()
    return {
        {"tdGetActiveSessionsWithCompletion:", as = "activeSessionsWithCompletion:"},
        {"tdTerminateSessionOkWithSessionId:completion:", as = "terminateSessionWithSessionId:completion:"},
        {"tdTerminateAllOtherSessionsOkWithCompletion:", as = "terminateAllOtherSessionsWithCompletion:"},
        {"tdSetInactiveSessionTtlOkWithInactiveSessionTtlDays:completion:", as = "setInactiveSessionTtlDays:completion:"},
        {"tdConfirmSessionOkWithSessionId:completion:", as = "confirmSessionWithSessionId:completion:"},
        {"tdConfirmQrCodeAuthenticationWithLink:completion:", as = "confirmQrCodeAuthenticationWithLink:completion:"},
        {"tdDisconnectWebsiteWithWebsiteId:completion:", as = "disconnectWebsiteWithWebsiteId:completion:"},
        {"tdDisconnectAllWebsitesWithCompletion:", as = "disconnectAllWebsitesWithCompletion:"},
        "connectedWebsitesWithCompletion:",
        "setSession:canAcceptCalls:canAcceptSecrets:completion:",
    }
end

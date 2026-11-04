function facade()
    return {
        {"tdGetProxiesWithCompletion:", as = "proxiesWithCompletion:"},
        {"tdPingProxyWithProxy:completion:", as = "pingProxy:completion:"},
        "proxyFromLink:completion:",
        "addProxy:enable:completion:",
        "editProxy:to:enable:completion:",
        "enableProxy:completion:",
        "disableProxyWithCompletion:",
        "removeProxy:completion:",
        "proxyLinkFor:completion:",
        "pingAllProxies:completion:",
        "beginBroadcastingConnectionState",
        "endBroadcastingConnectionState",
    }
end

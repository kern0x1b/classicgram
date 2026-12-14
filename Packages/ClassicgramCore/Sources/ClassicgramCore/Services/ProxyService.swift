import TDLibSwift

public struct ProxyService: Sendable {
    private let client: TDClient

    init(client: TDClient) {
        self.client = client
    }

    public func proxies() async throws -> AddedProxies {
        try await client.send(GetProxies())
    }
}

import TDLibSwift

public struct UserService: Sendable {
    private let client: TDClient

    init(client: TDClient) {
        self.client = client
    }

    public func fullInfo(_ userId: Int64) async throws -> UserFullInfo {
        try await client.send(GetUserFullInfo(userId: userId))
    }
}

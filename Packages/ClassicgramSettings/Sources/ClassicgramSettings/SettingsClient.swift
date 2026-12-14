import TDLibSwift

public protocol SettingsClient: Sendable {
    var updates: AsyncStream<Update> { get }
    func currentUser() async throws -> User
    func downloadFile(_ fileId: Int32) async throws -> File
}

extension TDClient: SettingsClient {
    public func currentUser() async throws -> User {
        try await send(GetMe())
    }

    public func downloadFile(_ fileId: Int32) async throws -> File {
        try await send(DownloadFile(fileId: fileId, priority: 1, offset: 0, limit: 0, synchronous: false))
    }
}

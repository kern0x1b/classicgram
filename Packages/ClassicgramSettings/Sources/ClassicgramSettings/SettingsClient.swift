import TDLibSwift

public protocol SettingsClient: Sendable {
    var updates: AsyncStream<Update> { get }
    func currentUser() async throws -> User
    func downloadFile(_ fileId: Int32) async throws -> File
    func logOut() async throws
}

extension TDClient: SettingsClient {
    public func currentUser() async throws -> User {
        try await send(GetMe())
    }

    public func downloadFile(_ fileId: Int32) async throws -> File {
        try await send(DownloadFile(fileId: fileId, priority: 1, offset: 0, limit: 0, synchronous: false))
    }

    public func logOut() async throws {
        _ = try await send(LogOut())
    }
}

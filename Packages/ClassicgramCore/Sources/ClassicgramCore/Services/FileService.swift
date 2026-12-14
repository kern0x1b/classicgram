import TDLibSwift

public struct FileService: Sendable {
    private let client: TDClient

    init(client: TDClient) {
        self.client = client
    }

    public func downloadFile(_ fileId: Int32, priority: Int32) async throws -> File {
        try await client.send(DownloadFile(fileId: fileId, priority: priority, offset: 0, limit: 0, synchronous: false))
    }
}

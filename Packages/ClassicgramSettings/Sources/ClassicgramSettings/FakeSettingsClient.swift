import TDLibSwift

public enum FakeResponse<Value: Sendable>: Sendable {
    case value(Value)
    case failure(TDLibError)
    case pending
}

public actor FakeSettingsClient: SettingsClient {
    public nonisolated let updates: AsyncStream<Update>
    private nonisolated let sink: AsyncStream<Update>.Continuation
    private let me: FakeResponse<User>
    private let download: FakeResponse<File>
    private let logOutResult: FakeResponse<Void>
    public private(set) var logOutCount = 0

    public init(
        me: FakeResponse<User>,
        download: FakeResponse<File> = .pending,
        logOut: FakeResponse<Void> = .value(())
    ) {
        let (updates, sink) = AsyncStream.makeStream(of: Update.self)
        self.updates = updates
        self.sink = sink
        self.me = me
        self.download = download
        self.logOutResult = logOut
    }

    public func currentUser() async throws -> User {
        try await resolve(me)
    }

    public func downloadFile(_ fileId: Int32) async throws -> File {
        try await resolve(download)
    }

    public func logOut() async throws {
        logOutCount += 1
        try await resolve(logOutResult)
    }

    public func push(_ update: Update) {
        sink.yield(update)
    }

    public func finish() {
        sink.finish()
    }

    private func resolve<Value>(_ response: FakeResponse<Value>) async throws -> Value {
        switch response {
        case .value(let value):
            return value
        case .failure(let error):
            throw error
        case .pending:
            try await Task.sleep(for: .seconds(86_400))
            throw CancellationError()
        }
    }
}

import Foundation

public actor TDClient {
    public nonisolated let updates: AsyncStream<Update>
    public nonisolated let diagnostics: AsyncStream<any Error>

    private nonisolated let receiveLoop: ReceiveLoop
    private nonisolated let transport: any TDLibTransport
    private nonisolated let updateSink: AsyncStream<Update>.Continuation
    private nonisolated let diagnosticSink: AsyncStream<any Error>.Continuation
    private var pending: [String: CheckedContinuation<Data, any Error>] = [:]
    private var requestCounter: UInt64 = 0
    private var isClosed = false

    public init(transport: any TDLibTransport) {
        let (messages, messageSink) = AsyncStream.makeStream(of: String.self)
        let (updates, updateSink) = AsyncStream.makeStream(of: Update.self)
        let (diagnostics, diagnosticSink) = AsyncStream.makeStream(of: (any Error).self)
        self.transport = transport
        self.receiveLoop = ReceiveLoop(transport: transport, sink: messageSink)
        self.updates = updates
        self.updateSink = updateSink
        self.diagnostics = diagnostics
        self.diagnosticSink = diagnosticSink
        Task { [weak self] in
            for await message in messages {
                guard let self else { return }
                await self.dispatch(message)
            }
        }
        receiveLoop.start()
    }

    deinit {
        receiveLoop.stop()
    }

    public func send<F: TDFunction>(_ function: F) async throws -> F.Response {
        let data = try await call(function)
        return try JSONDecoder().decode(F.Response.self, from: data)
    }

    public nonisolated func execute<F: TDFunction>(_ function: F) throws -> F.Response {
        let request = try TDWire.request(function, extra: nil)
        guard let response = transport.execute(request) else {
            throw TDClientError.noSynchronousResult
        }
        let data = Data(response.utf8)
        if try TDWire.envelope(data).type == "error" {
            throw try TDWire.tdLibError(data)
        }
        return try JSONDecoder().decode(F.Response.self, from: data)
    }

    public func close() {
        guard !isClosed else { return }
        isClosed = true
        receiveLoop.stop()
        let waiting = pending.values
        pending.removeAll()
        for continuation in waiting {
            continuation.resume(throwing: TDClientError.closed)
        }
        updateSink.finish()
        diagnosticSink.finish()
    }

    private func call<F: TDFunction>(_ function: F) async throws -> Data {
        guard !isClosed else { throw TDClientError.closed }
        requestCounter &+= 1
        let extra = String(requestCounter)
        let request = try TDWire.request(function, extra: extra)
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Data, any Error>) in
                if Task.isCancelled {
                    continuation.resume(throwing: CancellationError())
                    return
                }
                pending[extra] = continuation
                transport.send(request)
            }
        } onCancel: {
            Task { await self.cancel(extra) }
        }
    }

    private func cancel(_ extra: String) {
        pending.removeValue(forKey: extra)?.resume(throwing: CancellationError())
    }

    private func dispatch(_ message: String) {
        let data = Data(message.utf8)
        do {
            let envelope = try TDWire.envelope(data)
            guard let extra = envelope.extra else {
                updateSink.yield(try JSONDecoder().decode(Update.self, from: data))
                return
            }
            guard let continuation = pending.removeValue(forKey: extra) else { return }
            if envelope.type == "error" {
                do {
                    continuation.resume(throwing: try TDWire.tdLibError(data))
                } catch {
                    continuation.resume(throwing: error)
                }
            } else {
                continuation.resume(returning: data)
            }
        } catch {
            diagnosticSink.yield(error)
        }
    }
}

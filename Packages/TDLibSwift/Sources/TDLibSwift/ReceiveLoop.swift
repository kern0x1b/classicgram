import Foundation

final class ReceiveLoop: Sendable {
    private let transport: any TDLibTransport
    private let sink: AsyncStream<String>.Continuation
    private let flag = RunningFlag()

    init(transport: any TDLibTransport, sink: AsyncStream<String>.Continuation) {
        self.transport = transport
        self.sink = sink
    }

    func start() {
        let thread = Thread { [self] in
            while flag.isRunning {
                if let message = transport.receive(timeout: 1) {
                    sink.yield(message)
                }
            }
            sink.finish()
        }
        thread.name = "TDLibSwift.receive"
        thread.start()
    }

    func stop() {
        flag.stop()
    }
}

private final class RunningFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var running = true

    var isRunning: Bool {
        lock.lock()
        defer { lock.unlock() }
        return running
    }

    func stop() {
        lock.lock()
        running = false
        lock.unlock()
    }
}

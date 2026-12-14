import Foundation
import Synchronization

final class ReceiveLoop: Sendable {
    private let transport: any TDLibTransport
    private let sink: AsyncStream<String>.Continuation
    private let running = Atomic<Bool>(true)

    init(transport: any TDLibTransport, sink: AsyncStream<String>.Continuation) {
        self.transport = transport
        self.sink = sink
    }

    func start() {
        let thread = Thread { [self] in
            while running.load(ordering: .acquiring) {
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
        running.store(false, ordering: .releasing)
    }
}

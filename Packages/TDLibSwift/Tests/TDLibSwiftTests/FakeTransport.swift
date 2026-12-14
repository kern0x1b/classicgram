import Foundation
import TDLibSwift

final class FakeTransport: TDLibTransport, @unchecked Sendable {
    typealias Responder = @Sendable (String) -> [String]

    private let condition = NSCondition()
    private let responder: Responder
    private let synchronous: @Sendable (String) -> String?
    private var inbox: [String] = []
    private var sentRequests: [String] = []
    private var receivedOnMainThread = false

    init(
        responder: @escaping Responder = { _ in [] },
        synchronous: @escaping @Sendable (String) -> String? = { _ in nil }
    ) {
        self.responder = responder
        self.synchronous = synchronous
    }

    var requests: [String] {
        condition.lock()
        defer { condition.unlock() }
        return sentRequests
    }

    var receivedOffMainThread: Bool {
        condition.lock()
        defer { condition.unlock() }
        return !receivedOnMainThread
    }

    func push(_ message: String) {
        condition.lock()
        inbox.append(message)
        condition.broadcast()
        condition.unlock()
    }

    func send(_ request: String) {
        condition.lock()
        sentRequests.append(request)
        inbox.append(contentsOf: responder(request))
        condition.broadcast()
        condition.unlock()
    }

    func receive(timeout: Double) -> String? {
        condition.lock()
        defer { condition.unlock() }
        if Thread.isMainThread {
            receivedOnMainThread = true
        }
        if inbox.isEmpty {
            _ = condition.wait(until: Date(timeIntervalSinceNow: timeout))
        }
        return inbox.isEmpty ? nil : inbox.removeFirst()
    }

    func execute(_ request: String) -> String? {
        synchronous(request)
    }
}

struct FixtureError: Error {}

func requestExtra(_ request: String) throws -> String {
    let object = try JSONSerialization.jsonObject(with: Data(request.utf8)) as? [String: Any]
    guard let extra = object?["@extra"] as? String else { throw FixtureError() }
    return extra
}

func requestName(_ request: String) throws -> String {
    let object = try JSONSerialization.jsonObject(with: Data(request.utf8)) as? [String: Any]
    guard let name = object?["name"] as? String else { throw FixtureError() }
    return name
}

func answer(_ body: String, to request: String) throws -> String {
    "{\"@extra\":\"\(try requestExtra(request))\"," + String(body.dropFirst())
}

func optionAnswer(to request: String) throws -> String {
    try answer(#"{"@type":"optionValueString","value":"\#(try requestName(request))-value"}"#, to: request)
}

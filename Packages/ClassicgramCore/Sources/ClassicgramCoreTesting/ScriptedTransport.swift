import Foundation
import TDLibSwift

public final class ScriptedTransport: TDLibTransport, @unchecked Sendable {
    public typealias Responder = @Sendable (_ function: String) -> (any Encodable & Sendable)?

    private let condition = NSCondition()
    private let responder: Responder
    private var inbox: [String] = []
    private var sent: [String] = []

    public init(responder: @escaping Responder = { _ in nil }) {
        self.responder = responder
    }

    public var requests: [String] {
        condition.lock()
        defer { condition.unlock() }
        return sent
    }

    public func push(_ value: any Encodable & Sendable) throws {
        enqueue(try Self.encode(value, extra: nil))
    }

    public func send(_ request: String) {
        let fields = Self.fields(of: request)
        condition.lock()
        sent.append(request)
        condition.unlock()
        guard let extra = fields["@extra"] else {
            preconditionFailure("TDLib requests carry an @extra")
        }
        guard let answer = responder(fields["@type"] ?? "") else { return }
        enqueue(Self.encodeOrFail(answer, extra: extra))
    }

    public func receive(timeout: Double) -> String? {
        condition.lock()
        defer { condition.unlock() }
        if inbox.isEmpty {
            _ = condition.wait(until: Date(timeIntervalSinceNow: timeout))
        }
        return inbox.isEmpty ? nil : inbox.removeFirst()
    }

    public func execute(_ request: String) -> String? {
        nil
    }

    private func enqueue(_ message: String) {
        condition.lock()
        inbox.append(message)
        condition.broadcast()
        condition.unlock()
    }

    private static func fields(of request: String) -> [String: String] {
        guard
            let object = try? JSONSerialization.jsonObject(with: Data(request.utf8)) as? [String: Any]
        else {
            preconditionFailure("TDLib requests are JSON objects")
        }
        return object.reduce(into: [:]) { result, pair in
            if let text = pair.value as? String {
                result[pair.key] = text
            }
        }
    }

    private static func encodeOrFail(_ value: any Encodable & Sendable, extra: String) -> String {
        do {
            return try encode(value, extra: extra)
        } catch {
            preconditionFailure("scripted answer does not encode: \(error)")
        }
    }

    private static func encode(_ value: any Encodable & Sendable, extra: String?) throws -> String {
        let data = try JSONEncoder().encode(value)
        guard var object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw TDClientError.malformedRequest
        }
        if let extra {
            object["@extra"] = extra
        }
        return String(decoding: try JSONSerialization.data(withJSONObject: object), as: UTF8.self)
    }
}

import Foundation
import Testing
import TDLibSwift
import ClassicgramCoreTesting
@testable import ClassicgramCore

@MainActor
func makeSession(_ responder: @escaping ScriptedTransport.Responder = { _ in nil }) -> (AccountSession, ScriptedTransport) {
    let transport = ScriptedTransport(responder: responder)
    let session = AccountSession(client: TDClient(transport: transport), configuration: Fixtures.configuration)
    return (session, transport)
}

@MainActor
func eventually(_ condition: () -> Bool, sourceLocation: SourceLocation = #_sourceLocation) async throws {
    for _ in 0..<500 where !condition() {
        try await Task.sleep(for: .milliseconds(10))
    }
    #expect(condition(), sourceLocation: sourceLocation)
}

func requestBodies(_ requests: [String], function: String) throws -> [[String: Any]] {
    try requests.compactMap { request in
        let object = try JSONSerialization.jsonObject(with: Data(request.utf8)) as? [String: Any]
        return object?["@type"] as? String == function ? object : nil
    }
}

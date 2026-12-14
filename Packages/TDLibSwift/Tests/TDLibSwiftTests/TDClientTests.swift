import Foundation
import Testing
import TDLibSwift

struct TDClientTests {
    @Test func responseIsMatchedToItsRequest() async throws {
        let transport = FakeTransport { request in [(try? optionAnswer(to: request)) ?? ""] }
        let client = TDClient(transport: transport)
        let value = try await client.send(GetOption(name: "version"))
        #expect(value == .optionValueString(OptionValueString(value: "version-value")))
        let sent = try #require(transport.requests.first)
        let object = try JSONSerialization.jsonObject(with: Data(sent.utf8)) as? [String: Any]
        #expect(object?["@type"] as? String == "getOption")
        #expect(object?["name"] as? String == "version")
        #expect(object?["@extra"] is String)
        await client.close()
    }

    @Test func responsesArrivingOutOfOrderReachTheRightCallers() async throws {
        let holder = PairHolder()
        let transport = FakeTransport { request in holder.collect(request) }
        let client = TDClient(transport: transport)
        async let first = client.send(GetOption(name: "first"))
        async let second = client.send(GetOption(name: "second"))
        let (a, b) = try await (first, second)
        #expect(a == .optionValueString(OptionValueString(value: "first-value")))
        #expect(b == .optionValueString(OptionValueString(value: "second-value")))
        await client.close()
    }

    @Test func tdLibErrorsBecomeTypedErrors() async throws {
        let transport = FakeTransport { request in
            [(try? answer(#"{"@type":"error","code":400,"message":"Bad Request: chat not found"}"#, to: request)) ?? ""]
        }
        let client = TDClient(transport: transport)
        do {
            _ = try await client.send(GetOption(name: "missing"))
            Issue.record("expected a TDLibError")
        } catch let error as TDLibError {
            #expect(error.code == 400)
            #expect(error.message == "Bad Request: chat not found")
        }
        await client.close()
    }

    @Test func updatesDecodeIntoGeneratedKinds() async throws {
        let transport = FakeTransport()
        let client = TDClient(transport: transport)
        transport.push(#"{"@type":"updateOption","name":"version","value":{"@type":"optionValueString","value":"1.0"}}"#)
        transport.push(#"{"@type":"updateConnectionState","state":{"@type":"connectionStateReady"}}"#)
        transport.push(#"{"@type":"updateAuthorizationState","authorization_state":{"@type":"authorizationStateReady"}}"#)
        var received: [Update] = []
        for await update in client.updates {
            received.append(update)
            if received.count == 3 { break }
        }
        #expect(received == [
            .updateOption(UpdateOption(name: "version", value: .optionValueString(OptionValueString(value: "1.0")))),
            .updateConnectionState(UpdateConnectionState(state: .connectionStateReady)),
            .updateAuthorizationState(UpdateAuthorizationState(authorizationState: .authorizationStateReady)),
        ])
        await client.close()
    }

    @Test func unknownUpdateKindIsReportedAndDoesNotStopTheStream() async throws {
        let transport = FakeTransport()
        let client = TDClient(transport: transport)
        transport.push(#"{"@type":"updateNoSuchThing","extra":1}"#)
        transport.push(#"{"@type":"updateConnectionState","state":{"@type":"connectionStateReady"}}"#)
        var diagnostics = client.diagnostics.makeAsyncIterator()
        let error = try #require(await diagnostics.next())
        #expect(error is DecodingError)
        var updates = client.updates.makeAsyncIterator()
        let update = try #require(await updates.next())
        #expect(update == .updateConnectionState(UpdateConnectionState(state: .connectionStateReady)))
        await client.close()
    }

    @Test func concurrentRequestsEachGetTheirOwnAnswer() async throws {
        let transport = FakeTransport { request in [(try? optionAnswer(to: request)) ?? ""] }
        let client = TDClient(transport: transport)
        let names = (0..<100).map { "option\($0)" }
        let values = try await withThrowingTaskGroup(of: (String, OptionValue).self) { group in
            for name in names {
                group.addTask { (name, try await client.send(GetOption(name: name))) }
            }
            var collected: [String: OptionValue] = [:]
            for try await (name, value) in group {
                collected[name] = value
            }
            return collected
        }
        #expect(values.count == names.count)
        for name in names {
            #expect(values[name] == .optionValueString(OptionValueString(value: "\(name)-value")))
        }
        await client.close()
    }

    @Test func cancelledRequestThrowsAndClientKeepsWorking() async throws {
        let transport = FakeTransport { request in
            if (try? requestName(request)) == "silent" { return [] }
            return [(try? optionAnswer(to: request)) ?? ""]
        }
        let client = TDClient(transport: transport)
        let task = Task { try await client.send(GetOption(name: "silent")) }
        try await Task.sleep(for: .milliseconds(100))
        task.cancel()
        do {
            _ = try await task.value
            Issue.record("expected CancellationError")
        } catch is CancellationError {
        }
        let value = try await client.send(GetOption(name: "after"))
        #expect(value == .optionValueString(OptionValueString(value: "after-value")))
        await client.close()
    }

    @Test func executeReturnsSynchronousResultsAndErrors() throws {
        let transport = FakeTransport(synchronous: { request in
            (try? requestName(request)) == "broken"
                ? #"{"@type":"error","code":5,"message":"no such option"}"#
                : #"{"@type":"optionValueString","value":"1.0"}"#
        })
        let client = TDClient(transport: transport)
        #expect(try client.execute(GetOption(name: "version")) == .optionValueString(OptionValueString(value: "1.0")))
        do {
            _ = try client.execute(GetOption(name: "broken"))
            Issue.record("expected a TDLibError")
        } catch let error as TDLibError {
            #expect(error == TDLibError(code: 5, message: "no such option"))
        }
    }

    @Test func requestsAfterCloseFail() async throws {
        let client = TDClient(transport: FakeTransport())
        await client.close()
        await #expect(throws: TDClientError.closed) {
            try await client.send(GetOption(name: "version"))
        }
    }

    @Test func receiveLoopRunsOffTheMainThread() async throws {
        let transport = FakeTransport()
        let client = TDClient(transport: transport)
        transport.push(#"{"@type":"updateConnectionState","state":{"@type":"connectionStateReady"}}"#)
        var updates = client.updates.makeAsyncIterator()
        _ = await updates.next()
        #expect(transport.receivedOffMainThread)
        await client.close()
    }
}

final class PairHolder: @unchecked Sendable {
    private let lock = NSLock()
    private var held: [String] = []

    func collect(_ request: String) -> [String] {
        lock.lock()
        defer { lock.unlock() }
        held.append(request)
        guard held.count == 2 else { return [] }
        let replies = held.reversed().map { (try? optionAnswer(to: $0)) ?? "" }
        held.removeAll()
        return replies
    }
}

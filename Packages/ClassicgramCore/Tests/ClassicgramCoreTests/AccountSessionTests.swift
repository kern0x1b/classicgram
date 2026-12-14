import Foundation
import Testing
import TDLibSwift
@testable import ClassicgramCore

@MainActor
struct AccountSessionTests {
    @Test func waitingForParametersSendsTdlibParametersThenLocalization() async throws {
        let (session, transport) = makeSession { function in
            function == "setTdlibParameters" || function == "setOption" ? Ok() : nil
        }

        await session.process(.updateAuthorizationState(UpdateAuthorizationState(authorizationState: .authorizationStateWaitTdlibParameters)))

        #expect(session.authorizationState == .authorizationStateWaitTdlibParameters)
        #expect(session.failure == nil)
        let parameters = try #require(try requestBodies(transport.requests, function: "setTdlibParameters").first)
        #expect(parameters["api_id"] as? Int == 12345)
        #expect(parameters["api_hash"] as? String == "test-hash")
        #expect(parameters["use_test_dc"] as? Bool == false)
        #expect(parameters["database_directory"] as? String == "/tmp/classicgram-tests/database")
        #expect(parameters["files_directory"] as? String == "/tmp/classicgram-tests/database/files")
        #expect(parameters["database_encryption_key"] as? String == "AQID")
        #expect(parameters["use_message_database"] as? Bool == true)
        #expect(parameters["use_secret_chats"] as? Bool == true)
        #expect(parameters["system_language_code"] as? String == "en")
        #expect(parameters["application_version"] as? String == "1.16.48")
        let option = try #require(try requestBodies(transport.requests, function: "setOption").first)
        #expect(option["name"] as? String == "localization_target")
        #expect((option["value"] as? [String: Any])?["value"] as? String == "ios")
    }

    @Test func readyLoadsTheSignedInAccount() async throws {
        let (session, _) = makeSession { function in
            function == "getMe" ? Fixtures.user(id: 42) : nil
        }

        await session.process(.updateAuthorizationState(UpdateAuthorizationState(authorizationState: .authorizationStateReady)))

        #expect(session.authorizationState == .authorizationStateReady)
        #expect(session.meId == 42)
        #expect(session.me?.firstName == "Alexander")
    }

    @Test func closedForgetsTheAccount() async throws {
        let (session, _) = makeSession { function in
            function == "getMe" ? Fixtures.user(id: 42) : nil
        }
        await session.process(.updateAuthorizationState(UpdateAuthorizationState(authorizationState: .authorizationStateReady)))

        await session.process(.updateAuthorizationState(UpdateAuthorizationState(authorizationState: .authorizationStateClosed)))

        #expect(session.meId == nil)
        #expect(session.me == nil)
    }

    @Test func tdlibErrorOnParametersIsReported() async throws {
        let (session, _) = makeSession { function in
            function == "setTdlibParameters" ? TdError(code: 400, message: "Wrong database encryption key") : nil
        }

        await session.process(.updateAuthorizationState(UpdateAuthorizationState(authorizationState: .authorizationStateWaitTdlibParameters)))

        #expect(session.failure == "Wrong database encryption key")
    }

    @Test func failedAccountLoadIsReported() async throws {
        let (session, _) = makeSession { function in
            function == "getMe" ? TdError(code: 401, message: "Unauthorized") : nil
        }

        await session.process(.updateAuthorizationState(UpdateAuthorizationState(authorizationState: .authorizationStateReady)))

        #expect(session.failure == "Unauthorized")
        #expect(session.me == nil)
    }

    @Test func connectionStateFollowsUpdates() async throws {
        let (session, _) = makeSession()

        await session.process(.updateConnectionState(UpdateConnectionState(state: .connectionStateUpdating)))

        #expect(session.connectionState == .connectionStateUpdating)
    }

    @Test func runRoutesUpdatesFromTheTransport() async throws {
        let (session, transport) = makeSession { function in
            function == "setTdlibParameters" || function == "setOption" ? Ok() : nil
        }
        let running = Task { await session.run() }

        try transport.push(Update.updateAuthorizationState(UpdateAuthorizationState(authorizationState: .authorizationStateWaitTdlibParameters)))
        try await eventually { !transport.requests.isEmpty }
        try transport.push(Update.updateConnectionState(UpdateConnectionState(state: .connectionStateReady)))
        try await eventually { session.connectionState == .connectionStateReady }

        #expect(session.authorizationState == .authorizationStateWaitTdlibParameters)
        running.cancel()
    }
}

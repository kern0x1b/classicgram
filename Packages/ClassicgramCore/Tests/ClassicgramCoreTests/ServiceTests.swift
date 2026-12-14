import Foundation
import Testing
import TDLibSwift
import ClassicgramCoreTesting
@testable import ClassicgramCore

@MainActor
struct ServiceTests {
    @Test func premiumStateComesFromGetPremiumState() async throws {
        let premium = PremiumState(
            state: FormattedText(text: "Get Premium", entities: []),
            paymentOptions: [],
            animations: [],
            businessAnimations: []
        )
        let (session, transport) = makeSession { function in
            function == "getPremiumState" ? premium : nil
        }

        let state = try await session.account.premiumState()

        #expect(state == premium)
        #expect(try requestBodies(transport.requests, function: "getPremiumState").count == 1)
    }

    @Test func proxiesComeFromGetProxies() async throws {
        let proxies = AddedProxies(proxies: [
            AddedProxy(
                id: 3,
                lastUsedDate: 0,
                isEnabled: true,
                comment: "home",
                proxy: Proxy(
                    server: "proxy.example",
                    port: 443,
                    type: .proxyTypeSocks5(ProxyTypeSocks5(username: "", password: ""))
                )
            ),
        ])
        let (session, transport) = makeSession { function in
            function == "getProxies" ? proxies : nil
        }

        let result = try await session.proxies.proxies()

        #expect(result == proxies)
        #expect(result.proxies.first?.isEnabled == true)
        #expect(try requestBodies(transport.requests, function: "getProxies").count == 1)
    }

    @Test func archiveChatListSettingsComeFromGetArchiveChatListSettings() async throws {
        let settings = ArchiveChatListSettings(
            archiveAndMuteNewChatsFromUnknownUsers: true,
            keepUnmutedChatsArchived: false,
            keepChatsFromFoldersArchived: true
        )
        let (session, transport) = makeSession { function in
            function == "getArchiveChatListSettings" ? settings : nil
        }

        let result = try await session.chatService.archiveChatListSettings()

        #expect(result == settings)
        #expect(try requestBodies(transport.requests, function: "getArchiveChatListSettings").count == 1)
    }

    @Test func premiumPurchaseRequirementLogsOutAndKeepsTheState() async throws {
        let (session, transport) = makeSession { function in
            function == "logOut" ? Ok() : nil
        }
        let requirement = AuthorizationStateWaitPremiumPurchase(
            storeProductId: "premium",
            premiumDayCount: 30,
            supportEmailAddress: "support@example.com",
            supportEmailSubject: "Premium"
        )

        await session.process(.updateAuthorizationState(UpdateAuthorizationState(
            authorizationState: .authorizationStateWaitPremiumPurchase(requirement)
        )))

        #expect(session.premiumPurchase == requirement)
        #expect(session.authorizationState == .authorizationStateWaitPremiumPurchase(requirement))
        #expect(try requestBodies(transport.requests, function: "logOut").count == 1)
        #expect(session.failure == nil)
    }

    @Test func failedLogOutAfterPremiumRequirementIsReported() async throws {
        let (session, _) = makeSession { function in
            function == "logOut" ? TdError(code: 500, message: "Network error") : nil
        }
        let requirement = AuthorizationStateWaitPremiumPurchase(
            storeProductId: "premium",
            premiumDayCount: 30,
            supportEmailAddress: "",
            supportEmailSubject: ""
        )

        await session.process(.updateAuthorizationState(UpdateAuthorizationState(
            authorizationState: .authorizationStateWaitPremiumPurchase(requirement)
        )))

        #expect(session.failure == "Network error")
    }
}

import Foundation
import Observation
import TDLibSwift

@MainActor
@Observable
public final class Session {
    public private(set) var authorizationState: AuthorizationState?
    public private(set) var connectionState: ConnectionState?
    public private(set) var meId: Int64?
    public private(set) var failure: String?

    public let users: UserStore
    public let chats: ChatStore
    public let files: FileStore
    public let options: OptionStore
    public let account: AccountService
    public let proxies: ProxyService

    @ObservationIgnored private let client: TDClient
    @ObservationIgnored private let configuration: TDLibConfiguration

    public init(client: TDClient, configuration: TDLibConfiguration) {
        self.client = client
        self.configuration = configuration
        account = AccountService(client: client)
        proxies = ProxyService(client: client)
        users = UserStore(service: UserService(client: client))
        chats = ChatStore(service: ChatService(client: client))
        files = FileStore(service: FileService(client: client))
        options = OptionStore()
    }

    public var me: User? {
        meId.flatMap { users.user($0) }
    }

    public func run() async {
        for await update in client.updates {
            await process(update)
        }
    }

    public func process(_ update: Update) async {
        await UpdateRouter.route(update, in: self)
    }

    public func refreshMe() async throws -> User {
        let user = try await account.me()
        users.store(user)
        meId = user.id
        return user
    }

    func authorizationChanged(_ state: AuthorizationState) async {
        authorizationState = state
        switch state {
        case .authorizationStateWaitTdlibParameters:
            await sendTdlibParameters()
        case .authorizationStateReady:
            do {
                _ = try await refreshMe()
                failure = nil
            } catch {
                failure = Self.message(for: error)
            }
        case .authorizationStateClosed:
            meId = nil
        case .authorizationStateWaitPhoneNumber,
            .authorizationStateWaitPremiumPurchase,
            .authorizationStateWaitEmailAddress,
            .authorizationStateWaitEmailCode,
            .authorizationStateWaitCode,
            .authorizationStateWaitOtherDeviceConfirmation,
            .authorizationStateWaitRegistration,
            .authorizationStateWaitPassword,
            .authorizationStateLoggingOut,
            .authorizationStateClosing:
            break
        }
    }

    func connectionChanged(_ state: ConnectionState) {
        connectionState = state
    }

    private func sendTdlibParameters() async {
        do {
            _ = try await client.send(configuration.tdlibParameters)
            _ = try await client.send(
                SetOption(name: "localization_target", value: .optionValueString(OptionValueString(value: "ios")))
            )
            failure = nil
        } catch {
            failure = Self.message(for: error)
        }
    }

    private static func message(for error: any Error) -> String {
        if let tdError = error as? TDLibError {
            return tdError.message
        }
        return error.localizedDescription
    }
}

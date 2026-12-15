import ClassicgramCore
import Foundation
import Observation
import TDLibSwift
import os

public struct SettingsPhoto: Equatable, Sendable {
    public let uniqueId: String
    public let path: String
}

@Observable
@MainActor
public final class SettingsModel {
    public enum LoadState: Equatable, Sendable {
        case loading
        case loaded
        case failed(String)
    }

    public enum ConnectionStatus: Equatable, Sendable {
        case waitingForNetwork
        case connectingToProxy
        case connecting
        case updating
        case online
    }

    public private(set) var state: LoadState = .loading
    public private(set) var signOutFailed = false
    public private(set) var phone: String?
    public let showsStories: Bool

    private let session: AccountSession
    private let logger = Logger(subsystem: "ClassicgramSettings", category: "SettingsModel")

    public init(session: AccountSession, showsStories: Bool = true) {
        self.session = session
        self.showsStories = showsStories
    }

    public var profile: SettingsProfile? {
        session.me.map(SettingsProfile.init)
    }

    public var photo: SettingsPhoto? {
        guard let uniqueId = profile?.photoUniqueId, let path = session.files.localPath(uniqueId: uniqueId) else {
            return nil
        }
        return SettingsPhoto(uniqueId: uniqueId, path: path)
    }

    public var connectionStatus: ConnectionStatus {
        switch session.connectionState {
        case .connectionStateWaitingForNetwork: .waitingForNetwork
        case .connectionStateConnectingToProxy: .connectingToProxy
        case .connectionStateConnecting: .connecting
        case .connectionStateUpdating: .updating
        case .connectionStateReady, nil: profile == nil ? .connecting : .online
        }
    }

    public var content: SettingsContent {
        SettingsContent(
            state: state,
            profile: profile,
            photo: photo,
            connection: connectionStatus,
            showsStories: showsStories,
            phone: phone
        )
    }

    public var actions: SettingsActions {
        SettingsActions(
            load: { await self.load() },
            refreshPhoto: { await self.refreshPhoto() },
            logOut: {
                await self.logOut()
                return self.signOutFailed
            }
        )
    }

    public func load() async {
        state = .loading
        do {
            let user = try await session.refreshMe()
            state = .loaded
            await loadPhone(user.phoneNumber)
        } catch {
            state = .failed(Self.message(for: error))
        }
    }

    private func loadPhone(_ number: String) async {
        guard !number.isEmpty else {
            phone = nil
            return
        }
        do {
            let info = try await session.account.phoneNumberInfo(for: number)
            phone = SettingsPhone.display(info, rawNumber: number)
        } catch {
            logger.error("phone number info failed: \(error.localizedDescription, privacy: .public)")
            phone = nil
        }
    }

    public func refreshPhoto() async {
        guard let small = session.me?.profilePhoto?.small else { return }
        do {
            _ = try await session.files.download(small)
        } catch {
            logger.error("profile photo failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    public func logOut() async {
        signOutFailed = false
        do {
            try await session.account.logOut()
        } catch {
            logger.error("log out failed: \(error.localizedDescription, privacy: .public)")
            signOutFailed = true
        }
    }

    private static func message(for error: any Error) -> String {
        if let tdError = error as? TDLibError {
            return tdError.message
        }
        return error.localizedDescription
    }
}

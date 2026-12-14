import Foundation
import Observation
import TDLibSwift
import os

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
    public private(set) var profile: SettingsProfile?
    public private(set) var photoURL: URL?
    public private(set) var connection: ConnectionState?
    public private(set) var signOutFailed = false
    public let showsStories: Bool

    private let client: any SettingsClient
    private var photoFileId: Int32?
    private let logger = Logger(subsystem: "ClassicgramSettings", category: "SettingsModel")

    public init(client: any SettingsClient, showsStories: Bool = true) {
        self.client = client
        self.showsStories = showsStories
    }

    public var connectionStatus: ConnectionStatus {
        switch connection {
        case .connectionStateWaitingForNetwork: .waitingForNetwork
        case .connectionStateConnectingToProxy: .connectingToProxy
        case .connectionStateConnecting: .connecting
        case .connectionStateUpdating: .updating
        case .connectionStateReady, nil: profile == nil ? .connecting : .online
        }
    }

    public func start() async {
        await load()
        await observeUpdates()
    }

    public func observeUpdates() async {
        for await update in client.updates {
            await handle(update)
        }
    }

    public func load() async {
        state = .loading
        do {
            let user = try await client.currentUser()
            profile = SettingsProfile(user)
            state = .loaded
            await refreshPhoto(user.profilePhoto?.small)
        } catch {
            state = .failed(Self.message(for: error))
        }
    }

    public func logOut() async {
        signOutFailed = false
        do {
            try await client.logOut()
        } catch {
            logger.error("log out failed: \(error.localizedDescription, privacy: .public)")
            signOutFailed = true
        }
    }

    private func refreshPhoto(_ file: File?) async {
        do {
            try await updatePhoto(file)
        } catch {
            photoURL = nil
            logger.error("profile photo failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func handle(_ update: Update) async {
        if case .updateConnectionState(let change) = update {
            connection = change.state
            return
        }
        if case .updateUser(let change) = update, profile?.id == change.user.id {
            let previousPhoto = profile?.photoUniqueId
            let updated = SettingsProfile(change.user)
            profile = updated
            if updated.photoUniqueId != previousPhoto {
                await refreshPhoto(change.user.profilePhoto?.small)
            }
            return
        }
        if case .updateFile(let change) = update,
           change.file.id == photoFileId,
           let path = Self.downloadedPath(change.file) {
            photoURL = URL(filePath: path)
        }
    }

    private func updatePhoto(_ file: File?) async throws {
        guard let file else {
            photoFileId = nil
            photoURL = nil
            return
        }
        photoFileId = file.id
        if let path = Self.downloadedPath(file) {
            photoURL = URL(filePath: path)
            return
        }
        photoURL = nil
        let started = try await client.downloadFile(file.id)
        if let path = Self.downloadedPath(started) {
            photoURL = URL(filePath: path)
        }
    }

    private static func downloadedPath(_ file: File) -> String? {
        file.local.isDownloadingCompleted && !file.local.path.isEmpty ? file.local.path : nil
    }

    private static func message(for error: any Error) -> String {
        if let tdError = error as? TDLibError {
            return tdError.message
        }
        return error.localizedDescription
    }
}

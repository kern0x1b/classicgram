import ClassicgramCore
import ClassicgramCoreTesting
import Foundation
import Testing
import TDLibSwift
@testable import ClassicgramSettings

@MainActor
struct SettingsModelTests {
    @Test func loadsProfileFromGetMe() async {
        let session = SettingsFixtures.session { function in
            function == "getMe" ? SettingsFixtures.user(firstName: "Ada", lastName: "Lovelace") : nil
        }
        let model = SettingsModel(session: session)

        await model.load()

        #expect(model.state == .loaded)
        #expect(model.profile?.id == 42)
        #expect(model.profile?.fullName == "Ada Lovelace")
        #expect(model.photo == nil)
    }

    @Test func staysLoadingUntilGetMeAnswers() async {
        let model = SettingsModel(session: SettingsFixtures.session())

        let task = Task { await model.load() }
        await Task.yield()

        #expect(model.state == .loading)
        #expect(model.profile == nil)

        task.cancel()
        await task.value
    }

    @Test func reportsTDLibErrorMessage() async {
        let model = SettingsModel(session: SettingsFixtures.session { function in
            function == "getMe" ? TdError(code: 401, message: "Unauthorized") : nil
        })

        await model.load()

        #expect(model.state == .failed("Unauthorized"))
        #expect(model.profile == nil)
    }

    @Test func updateUserChangesNameOfCurrentAccount() async {
        let session = SettingsFixtures.session { function in
            function == "getMe" ? SettingsFixtures.user(firstName: "Ada", lastName: "Lovelace") : nil
        }
        let model = SettingsModel(session: session)
        await model.load()

        await session.process(.updateUser(UpdateUser(user: SettingsFixtures.user(firstName: "Grace", lastName: "Hopper"))))

        #expect(model.profile?.fullName == "Grace Hopper")
    }

    @Test func updateUserForAnotherAccountIsIgnored() async {
        let session = SettingsFixtures.session { function in
            function == "getMe" ? SettingsFixtures.user() : nil
        }
        let model = SettingsModel(session: session)
        await model.load()

        await session.process(.updateUser(UpdateUser(user: SettingsFixtures.user(id: 7, firstName: "Other"))))

        #expect(model.profile?.id == 42)
        #expect(model.profile?.firstName == "Alexander")
    }

    @Test func connectionStateUpdatesStatus() async {
        let session = SettingsFixtures.session { function in
            function == "getMe" ? SettingsFixtures.user() : nil
        }
        let model = SettingsModel(session: session)
        #expect(model.connectionStatus == .connecting)

        await model.load()
        #expect(model.connectionStatus == .online)

        await session.process(.updateConnectionState(UpdateConnectionState(state: .connectionStateWaitingForNetwork)))
        #expect(model.connectionStatus == .waitingForNetwork)
        await session.process(.updateConnectionState(UpdateConnectionState(state: .connectionStateUpdating)))
        #expect(model.connectionStatus == .updating)
    }

    @Test func downloadedProfilePhotoIsUsedAfterRefresh() async {
        let photo = SettingsFixtures.profilePhoto(fileId: 7, uniqueId: "photo-1")
        let downloaded = SettingsFixtures.file(id: 7, uniqueId: "photo-1", path: "/tmp/photo.jpg", completed: true)
        let session = SettingsFixtures.session { function in
            function == "getMe" ? SettingsFixtures.user(profilePhoto: photo) : nil
        }
        let model = SettingsModel(session: session)
        await model.load()
        await session.process(.updateFile(UpdateFile(file: downloaded)))

        await model.refreshPhoto()

        #expect(model.photo?.path == "/tmp/photo.jpg")
    }

    @Test func updateFileCompletesProfilePhoto() async {
        let photo = SettingsFixtures.profilePhoto(fileId: 7, uniqueId: "photo-1")
        let pending = SettingsFixtures.file(id: 7, uniqueId: "photo-1")
        let session = SettingsFixtures.session { function in
            switch function {
            case "getMe": SettingsFixtures.user(profilePhoto: photo)
            case "downloadFile": pending
            default: nil
            }
        }
        let model = SettingsModel(session: session)
        await model.load()
        await model.refreshPhoto()
        #expect(model.photo == nil)

        let completed = SettingsFixtures.file(id: 7, uniqueId: "photo-1", path: "/tmp/photo.jpg", completed: true)
        await session.process(.updateFile(UpdateFile(file: completed)))

        #expect(model.photo?.path == "/tmp/photo.jpg")
        #expect(model.photo?.uniqueId == "photo-1")
    }

    @Test func photoDownloadErrorKeepsTheScreenLoaded() async {
        let photo = SettingsFixtures.profilePhoto(fileId: 7, uniqueId: "photo-1")
        let session = SettingsFixtures.session { function in
            switch function {
            case "getMe": SettingsFixtures.user(profilePhoto: photo)
            case "downloadFile": TdError(code: 500, message: "File is not available")
            default: nil
            }
        }
        let model = SettingsModel(session: session)

        await model.load()
        await model.refreshPhoto()

        #expect(model.state == .loaded)
        #expect(model.profile?.fullName == "Alexander Havrysh")
        #expect(model.photo == nil)
    }

    @Test func logOutCallsTheClientOnce() async throws {
        let calls = CallCounter()
        let session = SettingsFixtures.session { function in
            switch function {
            case "getMe":
                return SettingsFixtures.user()
            case "logOut":
                calls.increment()
                return Ok()
            default:
                return nil
            }
        }
        let model = SettingsModel(session: session)
        await model.load()

        await model.logOut()

        #expect(model.signOutFailed == false)
        #expect(calls.value == 1)
    }

    @Test func logOutFailureIsReported() async {
        let session = SettingsFixtures.session { function in
            switch function {
            case "getMe": SettingsFixtures.user()
            case "logOut": TdError(code: 500, message: "Network error")
            default: nil
            }
        }
        let model = SettingsModel(session: session)
        await model.load()

        await model.logOut()

        #expect(model.signOutFailed)
        #expect(model.state == .loaded)
    }
}

final class CallCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0

    var value: Int {
        lock.lock()
        defer { lock.unlock() }
        return count
    }

    func increment() {
        lock.lock()
        count += 1
        lock.unlock()
    }
}

struct AvatarPaletteTests {
    @Test func slotFollowsMagnitudeModuloEight() {
        #expect(AvatarPalette.slot(for: 42) == 2)
        #expect(AvatarPalette.slot(for: -3) == 3)
        #expect(AvatarPalette.slot(for: 0) == 0)
    }

    @Test func initialsAreTheFirstCharacterUppercased() {
        #expect(AvatarPalette.initials(for: "alexander") == "A")
        #expect(AvatarPalette.initials(for: "") == "#")
    }
}

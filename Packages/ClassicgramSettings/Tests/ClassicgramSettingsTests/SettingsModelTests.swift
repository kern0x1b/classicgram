import Foundation
import TDLibSwift
import Testing
@testable import ClassicgramSettings

@MainActor
struct SettingsModelTests {
    @Test func loadsProfileFromGetMe() async {
        let client = FakeSettingsClient(me: .value(SettingsFixtures.user(firstName: "Ada", lastName: "Lovelace")))
        let model = SettingsModel(client: client)

        await model.load()

        #expect(model.state == .loaded)
        #expect(model.profile?.id == 42)
        #expect(model.profile?.fullName == "Ada Lovelace")
        #expect(model.photoURL == nil)
    }

    @Test func staysLoadingUntilGetMeAnswers() async {
        let client = FakeSettingsClient(me: .pending)
        let model = SettingsModel(client: client)

        let task = Task { await model.load() }
        await Task.yield()

        #expect(model.state == .loading)
        #expect(model.profile == nil)

        task.cancel()
        await task.value
    }

    @Test func reportsTDLibErrorMessage() async {
        let client = FakeSettingsClient(me: .failure(TDLibError(code: 401, message: "Unauthorized")))
        let model = SettingsModel(client: client)

        await model.load()

        #expect(model.state == .failed("Unauthorized"))
        #expect(model.profile == nil)
    }

    @Test func updateUserChangesNameOfCurrentAccount() async {
        let client = FakeSettingsClient(me: .value(SettingsFixtures.user(firstName: "Ada", lastName: "Lovelace")))
        let model = SettingsModel(client: client)
        await model.load()

        await client.push(.updateUser(UpdateUser(user: SettingsFixtures.user(firstName: "Grace", lastName: "Hopper"))))
        await client.finish()
        await model.observeUpdates()

        #expect(model.profile?.fullName == "Grace Hopper")
    }

    @Test func updateUserForAnotherAccountIsIgnored() async {
        let client = FakeSettingsClient(me: .value(SettingsFixtures.user()))
        let model = SettingsModel(client: client)
        await model.load()

        await client.push(.updateUser(UpdateUser(user: SettingsFixtures.user(id: 7, firstName: "Other"))))
        await client.finish()
        await model.observeUpdates()

        #expect(model.profile?.id == 42)
        #expect(model.profile?.firstName == "Alexander")
    }

    @Test func connectionStateUpdatesStatus() async {
        let client = FakeSettingsClient(me: .value(SettingsFixtures.user()))
        let model = SettingsModel(client: client)
        #expect(model.connectionStatus == .connecting)

        await model.load()
        #expect(model.connectionStatus == .online)

        await client.push(.updateConnectionState(UpdateConnectionState(state: .connectionStateWaitingForNetwork)))
        await client.push(.updateConnectionState(UpdateConnectionState(state: .connectionStateUpdating)))
        await client.finish()
        await model.observeUpdates()

        #expect(model.connectionStatus == .updating)
    }

    @Test func downloadedProfilePhotoIsUsedAtOnce() async {
        let photo = SettingsFixtures.profilePhoto(fileId: 7, uniqueId: "photo-1")
        let downloaded = SettingsFixtures.file(id: 7, uniqueId: "photo-1", path: "/tmp/photo.jpg", completed: true)
        let client = FakeSettingsClient(me: .value(SettingsFixtures.user(profilePhoto: photo)), download: .value(downloaded))
        let model = SettingsModel(client: client)

        await model.load()

        #expect(model.photoURL == URL(filePath: "/tmp/photo.jpg"))
    }

    @Test func updateFileCompletesProfilePhoto() async {
        let photo = SettingsFixtures.profilePhoto(fileId: 7, uniqueId: "photo-1")
        let pending = SettingsFixtures.file(id: 7, uniqueId: "photo-1")
        let client = FakeSettingsClient(me: .value(SettingsFixtures.user(profilePhoto: photo)), download: .value(pending))
        let model = SettingsModel(client: client)
        await model.load()
        #expect(model.photoURL == nil)

        let completed = SettingsFixtures.file(id: 7, uniqueId: "photo-1", path: "/tmp/photo.jpg", completed: true)
        await client.push(.updateFile(UpdateFile(file: completed)))
        await client.finish()
        await model.observeUpdates()

        #expect(model.photoURL == URL(filePath: "/tmp/photo.jpg"))
    }

    @Test func photoDownloadErrorKeepsTheScreenLoaded() async {
        let photo = SettingsFixtures.profilePhoto(fileId: 7, uniqueId: "photo-1")
        let client = FakeSettingsClient(
            me: .value(SettingsFixtures.user(profilePhoto: photo)),
            download: .failure(TDLibError(code: 500, message: "File is not available"))
        )
        let model = SettingsModel(client: client)

        await model.load()

        #expect(model.state == .loaded)
        #expect(model.profile?.fullName == "Alexander Havrysh")
        #expect(model.photoURL == nil)
    }

    @Test func logOutCallsTheClientOnce() async {
        let client = FakeSettingsClient(me: .value(SettingsFixtures.user()))
        let model = SettingsModel(client: client)
        await model.load()

        await model.logOut()

        #expect(await client.logOutCount == 1)
        #expect(model.signOutFailed == false)
    }

    @Test func logOutFailureIsReported() async {
        let client = FakeSettingsClient(
            me: .value(SettingsFixtures.user()),
            logOut: .failure(TDLibError(code: 500, message: "Network error"))
        )
        let model = SettingsModel(client: client)
        await model.load()

        await model.logOut()

        #expect(await client.logOutCount == 1)
        #expect(model.signOutFailed)
        #expect(model.state == .loaded)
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

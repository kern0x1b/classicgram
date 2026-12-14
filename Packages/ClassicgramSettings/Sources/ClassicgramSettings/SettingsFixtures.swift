import ClassicgramCore
import ClassicgramCoreTesting
import Foundation
import TDLibSwift

public enum SettingsFixtures {
    @MainActor
    public static func session(answers: @escaping ScriptedTransport.Responder = { _ in nil }) -> AccountSession {
        let configuration = TDLibConfiguration(
            apiId: 1,
            apiHash: "fixture",
            databaseDirectory: URL(filePath: "/tmp/classicgram-fixtures"),
            databaseEncryptionKey: Data(),
            systemLanguageCode: "en",
            deviceModel: "iPhone",
            systemVersion: "6.1.3",
            applicationVersion: "fixture"
        )
        return AccountSession(client: TDClient(transport: ScriptedTransport(responder: answers)), configuration: configuration)
    }

    public static func user(
        id: Int64 = 42,
        firstName: String = "Alexander",
        lastName: String = "Havrysh",
        username: String? = "alexander",
        phoneNumber: String = "380000000000",
        profilePhoto: ProfilePhoto? = nil
    ) -> User {
        User(
            id: id,
            firstName: firstName,
            lastName: lastName,
            usernames: username.map {
                Usernames(
                    activeUsernames: [$0],
                    disabledUsernames: [],
                    editableUsername: $0,
                    collectibleUsernames: [],
                    secondaryUsername: ""
                )
            },
            phoneNumber: phoneNumber,
            status: .userStatusEmpty,
            profilePhoto: profilePhoto,
            accentColorId: 0,
            backgroundCustomEmojiId: 0,
            profileAccentColorId: 0,
            profileBackgroundCustomEmojiId: 0,
            isContact: false,
            isMutualContact: false,
            isCloseFriend: false,
            isPremium: false,
            isSupport: false,
            restrictsNewChats: false,
            paidMessageStarCount: 0,
            haveAccess: true,
            type: .userTypeRegular,
            languageCode: "en",
            addedToAttachmentMenu: false
        )
    }

    public static func profilePhoto(fileId: Int32 = 7, uniqueId: String = "photo-1") -> ProfilePhoto {
        let small = file(id: fileId, uniqueId: uniqueId)
        return ProfilePhoto(
            id: 1,
            small: small,
            big: small,
            hasAnimation: false,
            isPersonal: false
        )
    }

    public static func file(id: Int32, uniqueId: String, path: String = "", completed: Bool = false) -> File {
        File(
            id: id,
            size: 0,
            expectedSize: 0,
            local: LocalFile(
                path: path,
                canBeDownloaded: true,
                canBeDeleted: false,
                isDownloadingActive: false,
                isDownloadingCompleted: completed,
                downloadOffset: 0,
                downloadedPrefixSize: 0,
                downloadedSize: 0
            ),
            remote: RemoteFile(
                id: uniqueId,
                uniqueId: uniqueId,
                isUploadingActive: false,
                isUploadingCompleted: false,
                uploadedSize: 0
            )
        )
    }
}

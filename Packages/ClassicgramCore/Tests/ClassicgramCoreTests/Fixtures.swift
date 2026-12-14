import Foundation
import TDLibSwift
@testable import ClassicgramCore

enum Fixtures {
    static let configuration = TDLibConfiguration(
        apiId: 12345,
        apiHash: "test-hash",
        databaseDirectory: URL(filePath: "/tmp/classicgram-tests/database"),
        databaseEncryptionKey: Data([1, 2, 3]),
        systemLanguageCode: "en",
        deviceModel: "iPhone",
        systemVersion: "6.1.3",
        applicationVersion: "1.16.48"
    )

    static func user(
        id: Int64 = 42,
        firstName: String = "Alexander",
        lastName: String = "Havrysh",
        username: String? = "alexander",
        phoneNumber: String = "380000000000",
        profilePhoto: ProfilePhoto? = nil,
        status: UserStatus = .userStatusEmpty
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
            status: status,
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

    static func file(id: Int32, uniqueId: String, path: String = "", completed: Bool = false, downloaded: Int64 = 0, size: Int64 = 0) -> File {
        File(
            id: id,
            size: size,
            expectedSize: size,
            local: LocalFile(
                path: path,
                canBeDownloaded: true,
                canBeDeleted: false,
                isDownloadingActive: !completed,
                isDownloadingCompleted: completed,
                downloadOffset: 0,
                downloadedPrefixSize: downloaded,
                downloadedSize: downloaded
            ),
            remote: RemoteFile(
                id: "remote-\(uniqueId)",
                uniqueId: uniqueId,
                isUploadingActive: false,
                isUploadingCompleted: false,
                uploadedSize: 0
            )
        )
    }

    static func chat(id: Int64, title: String = "Chat", positions: [ChatPosition] = []) throws -> Chat {
        let object: [String: Any] = [
            "@type": "chat",
            "id": id,
            "type": ["@type": "chatTypePrivate", "user_id": id],
            "title": title,
            "accent_color_id": 0,
            "background_custom_emoji_id": "0",
            "profile_accent_color_id": 0,
            "profile_background_custom_emoji_id": "0",
            "permissions": [
                "@type": "chatPermissions",
                "can_send_basic_messages": true,
                "can_send_audios": true,
                "can_send_documents": true,
                "can_send_photos": true,
                "can_send_videos": true,
                "can_send_video_notes": true,
                "can_send_voice_notes": true,
                "can_send_polls": true,
                "can_send_other_messages": true,
                "can_add_link_previews": true,
                "can_react_to_messages": true,
                "can_edit_tag": true,
                "can_change_info": true,
                "can_invite_users": true,
                "can_pin_messages": true,
                "can_create_topics": true,
            ],
            "positions": try positions.map { try jsonObject($0) },
            "chat_lists": [],
            "has_protected_content": false,
            "is_translatable": false,
            "is_marked_as_unread": false,
            "view_as_topics": false,
            "has_scheduled_messages": false,
            "has_welcome_messages": false,
            "can_be_deleted_only_for_self": false,
            "can_be_deleted_for_all_users": false,
            "can_be_reported": false,
            "default_disable_notification": false,
            "unread_count": 0,
            "last_read_inbox_message_id": 0,
            "last_read_outbox_message_id": 0,
            "unread_mention_count": 0,
            "unread_reaction_count": 0,
            "unread_poll_vote_count": 0,
            "notification_settings": [
                "@type": "chatNotificationSettings",
                "use_default_mute_for": true,
                "mute_for": 0,
                "use_default_sound": true,
                "sound_id": "0",
                "use_default_show_preview": true,
                "show_preview": true,
                "use_default_mute_stories": true,
                "mute_stories": false,
                "use_default_story_sound": true,
                "story_sound_id": "0",
                "use_default_show_story_poster": true,
                "show_story_poster": true,
                "use_default_disable_pinned_message_notifications": true,
                "disable_pinned_message_notifications": false,
                "use_default_disable_mention_notifications": true,
                "disable_mention_notifications": false,
            ],
            "available_reactions": ["@type": "chatAvailableReactionsAll", "max_reaction_count": 11],
            "message_auto_delete_time": 0,
            "video_chat": ["@type": "videoChat", "group_call_id": 0, "has_participants": false],
            "reply_markup_message_id": 0,
            "client_data": "",
        ]
        return try JSONDecoder().decode(Chat.self, from: JSONSerialization.data(withJSONObject: object))
    }

    static func position(_ list: ChatList, order: Int64, pinned: Bool = false) -> ChatPosition {
        ChatPosition(list: list, order: order, isPinned: pinned)
    }

    private static func jsonObject(_ position: ChatPosition) throws -> [String: Any] {
        let data = try JSONEncoder().encode(position)
        return try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
    }
}

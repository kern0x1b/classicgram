import ClassicgramCore
import ClassicgramCoreTesting
import Foundation
import TDLibSwift
@testable import ClassicgramChatList

final class FixtureCalls: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0

    func next() -> Int {
        lock.lock()
        defer { lock.unlock() }
        value += 1
        return value
    }
}

enum ChatListFixtures {
    @MainActor
    static func session(answers: @escaping ScriptedTransport.Responder = { _ in nil }) -> AccountSession {
        let configuration = TDLibConfiguration(
            apiId: 1,
            apiHash: "fixture",
            databaseDirectory: URL(filePath: "/tmp/classicgram-chatlist-fixtures"),
            databaseEncryptionKey: Data(),
            systemLanguageCode: "en",
            deviceModel: "iPhone",
            systemVersion: "6.1.3",
            applicationVersion: "fixture"
        )
        return AccountSession(client: TDClient(transport: ScriptedTransport(responder: answers)), configuration: configuration)
    }

    static func answers(
        pages: [any (Encodable & Sendable)],
        scopeMuteFor: Int32 = 0
    ) -> ScriptedTransport.Responder {
        let calls = FixtureCalls()
        return { function in
            switch function {
            case "loadChats":
                let index = calls.next() - 1
                return index < pages.count ? pages[index] : TdError(code: 404, message: "Not Found")
            case "getScopeNotificationSettings":
                return scopeSettings(muteFor: scopeMuteFor)
            default:
                return nil
            }
        }
    }

    static func scopeSettings(muteFor: Int32) -> ScopeNotificationSettings {
        ScopeNotificationSettings(
            muteFor: muteFor,
            soundId: 0,
            showPreview: true,
            useDefaultMuteStories: true,
            muteStories: false,
            storySoundId: 0,
            showStoryPoster: true,
            disablePinnedMessageNotifications: false,
            disableMentionNotifications: false
        )
    }

    static func user(id: Int64, firstName: String) -> User {
        User(
            id: id,
            firstName: firstName,
            lastName: "",
            usernames: nil,
            phoneNumber: "",
            status: .userStatusEmpty,
            profilePhoto: nil,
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

    static func message(
        id: Int64 = 1,
        senderId: Int64,
        outgoing: Bool = false,
        date: Int32,
        text: String,
        content: [String: Any]? = nil
    ) throws -> Message {
        let object: [String: Any] = [
            "@type": "message",
            "id": id,
            "sender_id": ["@type": "messageSenderUser", "user_id": senderId],
            "chat_id": 1,
            "is_outgoing": outgoing,
            "is_pinned": false,
            "is_from_offline": false,
            "can_be_saved": true,
            "has_timestamped_media": false,
            "is_channel_post": false,
            "is_paid_star_suggested_post": false,
            "is_paid_gram_suggested_post": false,
            "contains_unread_mention": false,
            "contains_unread_poll_votes": false,
            "date": date,
            "edit_date": 0,
            "unread_reactions": [],
            "self_destruct_in": 0,
            "auto_delete_in": 0,
            "via_bot_user_id": 0,
            "sender_business_bot_user_id": 0,
            "sender_boost_count": 0,
            "sender_tag": "",
            "paid_message_star_count": 0,
            "author_signature": "",
            "media_album_id": "0",
            "effect_id": "0",
            "summary_language_code": "",
            "content": content ?? [
                "@type": "messageText",
                "text": ["@type": "formattedText", "text": text, "entities": []],
            ],
            "ephemeral_message_id": 0,
            "chat_instance": "0",
        ]
        return try decode(Message.self, from: object)
    }

    static func chat(
        id: Int64,
        title: String = "Chat",
        positions: [ChatPosition] = [],
        unread: Int32 = 0,
        draft: String? = nil,
        lastMessage: Message? = nil,
        notificationMuteFor: Int32? = nil,
        group: Bool = false,
        readOutbox: Int64 = 0
    ) throws -> Chat {
        let type: [String: Any] = group
            ? ["@type": "chatTypeBasicGroup", "basic_group_id": id]
            : ["@type": "chatTypePrivate", "user_id": id]
        let notification: [String: Any] = [
            "@type": "chatNotificationSettings",
            "use_default_mute_for": notificationMuteFor == nil,
            "mute_for": Int(notificationMuteFor ?? 0),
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
        ]
        let draftMessage: Any = draft.map { text -> [String: Any] in
            [
                "@type": "draftMessage",
                "date": 0,
                "content": [
                    "@type": "draftMessageContentText",
                    "text": ["@type": "formattedText", "text": text, "entities": []],
                ],
                "effect_id": "0",
            ]
        } ?? NSNull()
        let lastMessageObject: Any = try lastMessage.map { try jsonObject($0) } ?? NSNull()
        let object: [String: Any] = [
            "@type": "chat",
            "id": id,
            "type": type,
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
            "last_message": lastMessageObject,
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
            "unread_count": unread,
            "last_read_inbox_message_id": 0,
            "last_read_outbox_message_id": readOutbox,
            "unread_mention_count": 0,
            "unread_reaction_count": 0,
            "unread_poll_vote_count": 0,
            "notification_settings": notification,
            "available_reactions": ["@type": "chatAvailableReactionsAll", "max_reaction_count": 11],
            "message_auto_delete_time": 0,
            "video_chat": ["@type": "videoChat", "group_call_id": 0, "has_participants": false],
            "reply_markup_message_id": 0,
            "client_data": "",
            "draft_message": draftMessage,
        ]
        return try decode(Chat.self, from: object)
    }

    static func position(_ list: ChatList, order: Int64, pinned: Bool = false) -> ChatPosition {
        ChatPosition(list: list, order: order, isPinned: pinned)
    }

    private static func jsonObject(_ value: any Encodable) throws -> [String: Any] {
        let data = try JSONEncoder().encode(AnyEncodable(value))
        return try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
    }

    private static func decode<T: Decodable>(_ type: T.Type, from object: [String: Any]) throws -> T {
        try JSONDecoder().decode(type, from: JSONSerialization.data(withJSONObject: object))
    }
}

private struct AnyEncodable: Encodable {
    private let encodeValue: (Encoder) throws -> Void

    init(_ value: any Encodable) {
        encodeValue = value.encode(to:)
    }

    func encode(to encoder: Encoder) throws {
        try encodeValue(encoder)
    }
}

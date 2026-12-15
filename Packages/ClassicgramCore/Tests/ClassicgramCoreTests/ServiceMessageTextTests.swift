import Foundation
import Testing
import TDLibSwift
@testable import ClassicgramCore

@MainActor
struct ServiceMessageTextTests {
    @Test
    func deletedMemberNamesComeFromTheUserLookup() throws {
        let message = try serviceMessage(
            senderId: 7,
            content: ["@type": "messageChatDeleteMember", "user_id": 9, "is_current_user": false]
        )
        let names: [Int64: String] = [7: "Anna", 9: "Pavel"]
        let line = ServiceMessageText.line(for: message, isChannel: false) { names[$0] }
        #expect(line == "Notification.Kicked")
        #expect(ServiceMessageText.referencedUserIds(in: message) == [7, 9])
    }

    @Test
    func unnamedSenderFallsBackToUnknown() throws {
        let message = try serviceMessage(
            senderId: 7,
            content: ["@type": "messageChatDeletePhoto"]
        )
        #expect(ServiceMessageText.line(for: message, isChannel: false) { _ in nil } == "Group.MessagePhotoRemoved")
        #expect(ServiceMessageText.line(for: message, isChannel: true) { _ in "Anna" } == "Channel.MessagePhotoRemoved")
    }

    @Test
    func unportedContentHasNoServiceLine() throws {
        let message = try serviceMessage(
            senderId: 7,
            content: ["@type": "messageText", "text": ["@type": "formattedText", "text": "Hi", "entities": []]]
        )
        #expect(ServiceMessageText.line(for: message, isChannel: false) { _ in "Anna" } == nil)
    }

    private func serviceMessage(senderId: Int64, content: [String: Any]) throws -> Message {
        let object: [String: Any] = [
            "@type": "message",
            "id": 1,
            "sender_id": ["@type": "messageSenderUser", "user_id": senderId],
            "chat_id": 1,
            "is_outgoing": false,
            "is_pinned": false,
            "is_from_offline": false,
            "can_be_saved": true,
            "has_timestamped_media": false,
            "is_channel_post": false,
            "is_paid_star_suggested_post": false,
            "is_paid_gram_suggested_post": false,
            "contains_unread_mention": false,
            "contains_unread_poll_votes": false,
            "date": 1_700_000_000,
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
            "ephemeral_message_id": 0,
            "chat_instance": "0",
            "content": content,
        ]
        return try JSONDecoder().decode(Message.self, from: JSONSerialization.data(withJSONObject: object))
    }
}

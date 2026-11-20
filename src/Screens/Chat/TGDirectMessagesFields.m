#import "TGDirectMessagesFields.h"
#import "TDLib.h"
#import "TGChatService.h"
#import "TGUserDisplayNameStore.h"
#import "TGDateUtils.h"
#import "TGStrings.h"
#import "TGLocalization.h"
#import "TGDirectMessagesDerivation.h"

static NSString *TGDMTopicDate(NSTimeInterval unix) {
	if (unix <= 0)
		return @"";
	return [TGDateUtils stringForMessageListDate:(int)unix];
}

NSString *TGDirectMessagesTopicPartnerName(TDDirectMessagesChatTopic *topic) {
	TDMessageSender *sender = topic.senderId;
	int64_t senderChatId = [sender isKindOfClass:TDMessageSenderChat.class]
		? ((TDMessageSenderChat *)sender).chatId
		: 0;
	if (senderChatId)
		return [TGChatService titleForChatId:senderChatId];
	int64_t senderUserId = [sender isKindOfClass:TDMessageSenderUser.class]
		? ((TDMessageSenderUser *)sender).userId
		: 0;
	return [TGUserDisplayNameStore nameForUserId:senderUserId];
}

NSString *TGDirectMessagesTopicTitle(TDDirectMessagesChatTopic *topic) {
	NSString *name = TGDirectMessagesTopicPartnerName(topic);
	if (!name.length)
		name = TGStr_Community_Request_UnknownRequester();
	NSInteger unread = topic.unreadCount;
	BOOL markedUnread = topic.isMarkedAsUnread;
	return (unread > 0 || markedUnread)
		? [NSString stringWithFormat:@"%@ (%ld)", name, (long)MAX(unread, 1)]
		: name;
}

NSString *TGDirectMessagesTopicSubtitle(TDDirectMessagesChatTopic *topic) {
	NSString *preview = TGDirectMessagesPreviewText(topic.lastMessage);
	NSString *date = TGDMTopicDate(topic.lastMessage.date);
	return preview.length && date.length
		? [NSString stringWithFormat:@"%@ · %@", preview, date]
		: (preview.length ? preview : date);
}

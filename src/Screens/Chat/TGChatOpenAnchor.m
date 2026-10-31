#import "TGChatOpenAnchor.h"

static const int64_t TGChatOldestMessageId = 1;

TGChatOpenAnchorKind TGChatOpenAnchorKindFor(BOOL pinnedToMessageOrTopic, NSInteger unreadOnOpen,
	BOOL hasRememberedPosition) {
	if (pinnedToMessageOrTopic)
		return TGChatOpenAnchorNone;
	if (unreadOnOpen > 0)
		return TGChatOpenAnchorUnread;
	return hasRememberedPosition ? TGChatOpenAnchorRemembered : TGChatOpenAnchorNone;
}

int64_t TGChatUnreadAnchorMessageId(int64_t lastReadInboxMessageId) {
	return lastReadInboxMessageId != 0 ? lastReadInboxMessageId : TGChatOldestMessageId;
}

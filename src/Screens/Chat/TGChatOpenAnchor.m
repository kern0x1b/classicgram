#import "TGChatOpenAnchor.h"

TGChatOpenAnchorKind TGChatOpenAnchorKindFor(BOOL pinnedToMessageOrTopic, NSInteger unreadOnOpen,
	BOOL hasRememberedPosition) {
	if (pinnedToMessageOrTopic)
		return TGChatOpenAnchorNone;
	if (unreadOnOpen > 0)
		return TGChatOpenAnchorUnread;
	return hasRememberedPosition ? TGChatOpenAnchorRemembered : TGChatOpenAnchorNone;
}

BOOL TGChatMessageCountsAsUnread(BOOL outgoingOrService, int64_t messageId, int64_t lastReadInboxMessageId,
	BOOL readThisSession) {
	return !outgoingOrService && messageId > lastReadInboxMessageId && !readThisSession;
}

BOOL TGChatUnreadStartIsLoaded(int64_t lastReadInboxMessageId, NSInteger unreadOnOpen, NSInteger loadedUnread) {
	if (lastReadInboxMessageId != 0)
		return YES;
	return loadedUnread >= unreadOnOpen;
}

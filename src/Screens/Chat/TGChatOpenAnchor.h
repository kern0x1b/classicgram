#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, TGChatOpenAnchorKind) {
	TGChatOpenAnchorNone,
	TGChatOpenAnchorUnread,
	TGChatOpenAnchorRemembered
};

TGChatOpenAnchorKind TGChatOpenAnchorKindFor(BOOL pinnedToMessageOrTopic, NSInteger unreadOnOpen,
	BOOL hasRememberedPosition);
BOOL TGChatMessageCountsAsUnread(BOOL outgoingOrService, int64_t messageId, int64_t lastReadInboxMessageId,
	BOOL readThisSession);
BOOL TGChatUnreadStartIsLoaded(int64_t lastReadInboxMessageId, NSInteger unreadOnOpen, NSInteger loadedUnread);

NS_ASSUME_NONNULL_END

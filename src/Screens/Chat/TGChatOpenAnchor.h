#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, TGChatOpenAnchorKind) {
	TGChatOpenAnchorNone,
	TGChatOpenAnchorUnread,
	TGChatOpenAnchorRemembered
};

TGChatOpenAnchorKind TGChatOpenAnchorKindFor(BOOL pinnedToMessageOrTopic, NSInteger unreadOnOpen,
	BOOL hasRememberedPosition);
int64_t TGChatUnreadAnchorMessageId(int64_t lastReadInboxMessageId);

NS_ASSUME_NONNULL_END

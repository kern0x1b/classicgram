#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Pinned)
- (void)paintBannerGround:(UIView *)view;
- (void)showAllPinnedMessages;
- (void)unpinEverything;
- (void)loadPinnedMessage;
- (BOOL)isMessagePinnedLocally:(int64_t)messageId;
- (void)purgeDeletedPinnedMessageId:(int64_t)messageId;
- (void)refreshEditedPinnedMessage:(TGMessagePresentation *)message;
- (void)paintBannerGround:(UIView *)banner;
- (void)jumpToMessageId:(int64_t)messageId inCurrentChatNotFound:(void (^)(void))notFound;
- (void)loadDeeperHistoryAndScrollTo:(int64_t)messageId;
- (NSArray *)messagesMerging:(NSArray *)incoming;

@end

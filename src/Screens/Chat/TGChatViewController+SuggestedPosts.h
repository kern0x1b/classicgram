#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (SuggestedPosts)
- (void)confirmApproveSuggestedPost:(int64_t)messageId price:(NSString *)price senderName:(NSString *)senderName;
- (void)performApproveSuggestedPost;
- (void)showDeclineSuggestedPostPrompt:(int64_t)messageId;
- (void)beginSuggestPostForMessageId:(int64_t)messageId currentPrice:(NSString *)priceText;
- (void)showSuggestPostTimingSheet;
- (void)runSuggestPostTimingOption:(NSString *)title;
- (void)performAddOfferWithSendDate:(int64_t)sendDate;
- (void)performDeclineSuggestedPostWithComment:(NSString *)comment;

@end

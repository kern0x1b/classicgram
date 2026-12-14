#import "TGChatListViewControllerInternal.h"

@interface TGChatListViewController (Stories)
- (NSString *)storyTitleForChat:(int64_t)chatId;
- (NSNumber *)storyPhotoFileIdForChat:(int64_t)chatId;
- (void)mergeStoryPosterForChat:(int64_t)chatId attempt:(NSInteger)attempt;

@end

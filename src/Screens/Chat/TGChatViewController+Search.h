#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Search)
- (void)searchChatForTag:(NSString *)tag;
- (void)toggleChatSearch;
- (UIImage *)avatarForUser:(int64_t)userId name:(NSString *)name;
- (UIImage *)avatarForChat:(int64_t)chatId name:(NSString *)name;

@end

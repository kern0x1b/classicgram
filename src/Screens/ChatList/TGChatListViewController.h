#import <UIKit/UIKit.h>
#import "TGChatListController.h"

extern NSString *const TGChatListFirstLayoutCommittedNotification;

@interface TGChatListViewController : TGChatListController <UIActionSheetDelegate>
@end

@interface TGChatListViewController (Public)

- (void)actionsTapped;
- (void)addStory;
- (void)markCurrentListAsRead;
- (void)openFolderManagement;

- (void)prefetchOpenHistoryForChat:(int64_t)chatId;

@end

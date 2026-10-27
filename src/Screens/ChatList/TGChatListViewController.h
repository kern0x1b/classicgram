#import <UIKit/UIKit.h>
#import "TGTableScreenController.h"

@interface TGChatListViewController : TGTableScreenController <UIActionSheetDelegate>
@end

@interface TGChatListViewController (Public)

- (void)actionsTapped;
- (void)addStory;
- (void)markCurrentListAsRead;
- (void)openFolderManagement;

- (void)prefetchOpenHistoryForChat:(int64_t)chatId;

@end

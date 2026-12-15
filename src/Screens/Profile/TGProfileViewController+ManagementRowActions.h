#import <UIKit/UIKit.h>
#import "TGProfileManageRow.h"

#import "TGProfileViewController.h"

@interface TGProfileViewController (ManagementRowActions)

- (void)openChatId:(int64_t)chatId title:(NSString *)title;
- (void)openManageAction:(TGProfileManageRow)action;
- (void)openManageRow:(NSInteger)row;

@end

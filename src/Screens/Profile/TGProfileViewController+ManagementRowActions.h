#import <UIKit/UIKit.h>

@interface TGProfileViewController (ManagementRowActions)

- (void)openChatId:(int64_t)chatId title:(NSString *)title;
- (void)openManageAction:(NSString *)action;
- (void)openManageRow:(NSInteger)row;

@end

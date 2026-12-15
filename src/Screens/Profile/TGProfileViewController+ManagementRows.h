#import <UIKit/UIKit.h>

#import "TGProfileViewController.h"

@interface TGProfileViewController (ManagementRows)

- (void)rebuildManageRows;
- (void)appendVideoChatManageRowsTo:(NSMutableArray *)rows;
- (void)appendMembershipManageRowsTo:(NSMutableArray *)rows admin:(BOOL)admin;
- (void)appendChatEditingManageRowsTo:(NSMutableArray *)rows;
- (void)appendChannelManageRowsTo:(NSMutableArray *)rows admin:(BOOL)admin;
- (void)appendUsernamesManageRowTo:(NSMutableArray *)rows;
- (void)appendGroupManageRowsTo:(NSMutableArray *)rows admin:(BOOL)admin;
- (void)appendFlagManageRowsTo:(NSMutableArray *)rows admin:(BOOL)admin;
- (NSString *)forumRowValue;
- (NSString *)slowModeTitle:(NSInteger)seconds;

@end

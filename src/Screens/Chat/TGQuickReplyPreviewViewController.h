#import <UIKit/UIKit.h>
#import "TGQuickReplyPreviewLayoutHost.h"

@interface TGQuickReplyPreviewViewController : UITableViewController <UIAlertViewDelegate>
@property (nonatomic, assign) NSInteger shortcutId;
@property (nonatomic, copy) NSString *shortcutName;
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, copy) void (^onSent)(void);
@property (nonatomic, strong) TGQuickReplyPreviewLayoutHost *layoutHost;
@property (nonatomic, strong) id messagesUpdatedObserverToken;
@property (nonatomic, strong) id shortcutsUpdatedObserverToken;
@property (nonatomic, assign) int64_t editingMessageId;
@end

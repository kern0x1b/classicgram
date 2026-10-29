#import "TGInviteLinksScreenController.h"

@interface TGInviteLinksViewController : TGInviteLinksScreenController

@property (nonatomic, assign) int64_t chatId;

- (instancetype)initWithChatId:(int64_t)chatId;

@end

#import "TGTableScreenController.h"

@interface TGInviteLinksViewController : TGTableScreenController

@property (nonatomic, assign) int64_t chatId;

- (instancetype)initWithChatId:(int64_t)chatId;

@end

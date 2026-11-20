#import "TGGroupPublicLinkController.h"

@interface TGGroupPublicLinkViewController : TGGroupPublicLinkController

@property (nonatomic, copy) void (^onChanged)(void);

- (id)initWithChatId:(int64_t)chatId username:(NSString *)username isChannel:(BOOL)isChannel;

@end

#import "TGGroupPublicLinkScreenController.h"

@interface TGGroupPublicLinkViewController : TGGroupPublicLinkScreenController

@property (nonatomic, copy) void (^onChanged)(void);

- (id)initWithChatId:(int64_t)chatId username:(NSString *)username isChannel:(BOOL)isChannel;

@end

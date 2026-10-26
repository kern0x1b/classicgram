#import "TGTableScreenController.h"

@interface TGGroupPublicLinkViewController : TGTableScreenController

@property (nonatomic, copy) void (^onChanged)(void);

- (id)initWithChatId:(int64_t)chatId username:(NSString *)username isChannel:(BOOL)isChannel;

@end

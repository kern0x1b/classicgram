#import "TGTableScreenController.h"

@interface TGGroupAddMembersViewController : TGTableScreenController

@property (nonatomic, copy) void (^onAdded)(void);

- (id)initWithChatId:(int64_t)chatId;

@end

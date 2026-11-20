#import "TGGroupAddMembersController.h"

@interface TGGroupAddMembersViewController : TGGroupAddMembersController

@property (nonatomic, copy) void (^onAdded)(void);

- (id)initWithChatId:(int64_t)chatId;

@end

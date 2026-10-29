#import "TGGroupAddMembersScreenController.h"

@interface TGGroupAddMembersViewController : TGGroupAddMembersScreenController

@property (nonatomic, copy) void (^onAdded)(void);

- (id)initWithChatId:(int64_t)chatId;

@end

#import "TGOldChannelsController.h"

@interface TGOldChannelsViewController : TGOldChannelsController

@property (nonatomic, strong) NSArray *chats;
@property (nonatomic, copy) void (^onLeft)(void);

@end

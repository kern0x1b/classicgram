#import "TGOldChannelsScreenController.h"

@interface TGOldChannelsViewController : TGOldChannelsScreenController

@property (nonatomic, strong) NSArray *chats;
@property (nonatomic, copy) void (^onLeft)(void);

@end

#import "TGTableScreenController.h"

@interface TGOldChannelsViewController : TGTableScreenController

@property (nonatomic, strong) NSArray *chats;
@property (nonatomic, copy) void (^onLeft)(void);

@end

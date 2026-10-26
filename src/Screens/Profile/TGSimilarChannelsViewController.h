#import "TGTableScreenController.h"

@interface TGSimilarChannelsViewController : TGTableScreenController
@property (nonatomic, copy) NSArray *chats;
@property (nonatomic, assign) NSInteger total;
@property (nonatomic, copy) void (^onPick)(NSDictionary *chat);
@end

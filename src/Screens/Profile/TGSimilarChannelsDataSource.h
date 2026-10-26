#import <Foundation/Foundation.h>
#import "TGSimilarChannelsScreen.h"

@interface TGSimilarChannelsDataSource : NSObject <TGSimilarChannelsScreenSource>

@property (nonatomic, copy) NSArray *chats;
@property (nonatomic, assign) NSInteger total;
@property (nonatomic, copy) void (^onPick)(NSDictionary *chat);

@end

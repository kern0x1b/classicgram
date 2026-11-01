#import <Foundation/Foundation.h>
#import "TGSimilarChannelsBridge.h"

@interface TGSimilarChannelsScreenBridge : NSObject <TGSimilarChannelsBridge>

- (instancetype)initWithChats:(NSArray *)chats total:(NSInteger)total;

@end

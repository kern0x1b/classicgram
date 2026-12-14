#import <Foundation/Foundation.h>
#import "TGSimilarChannelsBridge.h"

@class TDChat;

@interface TGSimilarChannelsScreenBridge : NSObject <TGSimilarChannelsBridge>

- (instancetype)initWithChats:(NSArray<TDChat *> *)chats total:(NSInteger)total;

@end

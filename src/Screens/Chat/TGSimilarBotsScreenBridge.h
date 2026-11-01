#import <Foundation/Foundation.h>
#import "TGSimilarBotsBridge.h"

@interface TGSimilarBotsScreenBridge : NSObject <TGSimilarBotsBridge>

- (instancetype)initWithBotUserId:(int64_t)botUserId;

@end

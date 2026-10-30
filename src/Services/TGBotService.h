#import <Foundation/Foundation.h>

@class TDError;

@interface TGBotService : NSObject

+ (void)resolveBotForUsername:(NSString *)username
				   completion:(void (^)(int64_t botUserId, TDError *error))completion;

@end

#import "TGBotService+Facade.h"

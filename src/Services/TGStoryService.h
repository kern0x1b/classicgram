#import <Foundation/Foundation.h>
#import "TGClient+Stories.h"

@class TDError;

@interface TGStoryService : NSObject

+ (void)resolveStoryLink:(NSString *)link completion:(void (^)(int64_t chatId, NSInteger storyId, TDError *_Nullable error))completion;

@end

#import "TGStoryService+Facade.h"

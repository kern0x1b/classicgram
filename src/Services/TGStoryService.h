#import <Foundation/Foundation.h>
#import "TGClient+Stories.h"

@class TDError;
@class TDStory;

@interface TGStoryService : NSObject

+ (void)resolveStoryLink:(NSString *)link completion:(void (^)(int64_t chatId, NSInteger storyId, TDError *_Nullable error))completion;

+ (void)storyForMessageWithChatId:(int64_t)chatId messageId:(int64_t)messageId completion:(void (^)(TDStory *_Nullable story, TDError *_Nullable error))completion;

@end

#import "TGStoryService+Facade.h"

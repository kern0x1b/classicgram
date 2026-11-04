#import <Foundation/Foundation.h>

@class TDError;

@interface TGStoryService : NSObject

+ (void)openStory:(NSInteger)storyId inChat:(int64_t)chatId;

+ (void)closeStory:(NSInteger)storyId inChat:(int64_t)chatId;

+ (void)resolveStoryLink:(NSString *)link completion:(void (^)(int64_t chatId, NSInteger storyId, TDError *_Nullable error))completion;

@end

#import "TGStoryService+Facade.h"

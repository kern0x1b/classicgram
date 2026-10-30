#import <Foundation/Foundation.h>

@interface TGStoryService : NSObject

+ (void)openStory:(NSInteger)storyId inChat:(int64_t)chatId;

+ (void)closeStory:(NSInteger)storyId inChat:(int64_t)chatId;

@end

#import "TGStoryService+Facade.h"

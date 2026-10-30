#import "TGStoryService.h"
#import "TGClient.h"
#import "TGClient+TDSenders.h"

@implementation TGStoryService

+ (void)openStory:(NSInteger)storyId inChat:(int64_t)chatId {
	[[TGClient shared] tdOpenStoryWithStoryPosterChatId:chatId storyId:(int32_t)storyId completion:nil];
}

+ (void)closeStory:(NSInteger)storyId inChat:(int64_t)chatId {
	[[TGClient shared] tdCloseStoryWithStoryPosterChatId:chatId storyId:(int32_t)storyId completion:nil];
}

@end

#import "TGStoryPoster.h"
#import "TDLib.h"
#import "TGStoryDerivation.h"

@implementation TGStoryPoster

+ (instancetype)posterForChatId:(int64_t)chatId
						  title:(NSString *)title
						 active:(TDChatActiveStories *)active {
	if (active.stories.count == 0 || TGStoryActiveIsArchived(active))
		return nil;

	NSMutableArray<NSNumber *> *ids = [NSMutableArray arrayWithCapacity:active.stories.count];
	for (TDStoryInfo *info in active.stories)
		[ids addObject:@(info.storyId)];

	TGStoryPoster *poster = [[TGStoryPoster alloc] init];
	poster.chatId = chatId;
	poster.title = title ?: @"";
	poster.order = active.order;
	poster.storyIds = ids;
	return poster;
}

+ (instancetype)currentChatPosterWithChatId:(int64_t)chatId
									  title:(NSString *)title
								   storyIds:(NSArray<NSNumber *> *)storyIds {
	TGStoryPoster *poster = [[TGStoryPoster alloc] init];
	poster.chatId = chatId;
	poster.title = title ?: @"";
	poster.order = 0;
	poster.storyIds = storyIds ?: @[];
	return poster;
}

@end

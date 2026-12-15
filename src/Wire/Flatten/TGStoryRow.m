#import "TGStoryRow.h"

@implementation TGStoryRow

- (instancetype)initWithStory:(TDStory *)story {
	self = [super init];
	if (self) {
		_storyId = story.identifier;
		_chatId = story.posterChatId;
		_date = story.date;
		_caption = story.caption.text ?: @"";
		_contentKind = story.content.kind;
		_canAddToAlbum = story.canBeAddedToAlbum;
	}
	return self;
}

+ (NSArray<TGStoryRow *> *)rowsOfStories:(NSArray<TDStory *> *)stories {
	NSMutableArray<TGStoryRow *> *out = [NSMutableArray arrayWithCapacity:stories.count];
	for (TDStory *story in stories) {
		if (story.identifier != 0)
			[out addObject:[[TGStoryRow alloc] initWithStory:story]];
	}
	return out;
}

@end

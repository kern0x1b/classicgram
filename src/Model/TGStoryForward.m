#import "TGStoryForward.h"

@implementation TGStoryForward

- (instancetype)initWithPublicForward:(TDPublicForward *)forward {
	self = [super init];
	if (self) {
		if (forward.kind == TDPublicForwardKindPublicForwardStory) {
			TDStory *story = ((TDPublicForwardStory *)forward).story;
			_chatId = story.posterChatId;
			_date = story.date;
			_storyId = story.identifier;
			_isStory = YES;
		} else {
			TDMessage *message = ((TDPublicForwardMessage *)forward).message;
			_chatId = message.chatId;
			_date = message.date;
			_isStory = NO;
		}
	}
	return self;
}

+ (NSArray<TGStoryForward *> *)forwardsOfPublicForwards:(NSArray<TDPublicForward *> *)forwards {
	NSMutableArray<TGStoryForward *> *out = [NSMutableArray arrayWithCapacity:forwards.count];
	for (TDPublicForward *forward in forwards) {
		if (forward.kind == TDPublicForwardKindPublicForwardStory) {
			TDStory *story = ((TDPublicForwardStory *)forward).story;
			if (story.identifier == 0)
				continue;
		} else if (((TDPublicForwardMessage *)forward).message == nil) {
			continue;
		}
		[out addObject:[[TGStoryForward alloc] initWithPublicForward:forward]];
	}
	return out;
}

@end

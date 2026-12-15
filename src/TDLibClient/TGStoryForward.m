#import "TGStoryForward.h"
#import "TDLib.h"
#import "TGStoryItem.h"

@implementation TGStoryForward

+ (instancetype)forwardOfStory:(TGStoryItem *)story {
	TGStoryForward *forward = [[TGStoryForward alloc] init];
	forward->_storyId = story.identifier;
	forward->_chatId = story.chatId;
	forward->_date = story.date;
	forward->_isStory = YES;
	return forward;
}

+ (instancetype)forwardOfMessage:(TDMessage *)message {
	if (!message)
		return nil;
	TGStoryForward *forward = [[TGStoryForward alloc] init];
	forward->_chatId = message.chatId;
	forward->_date = message.date;
	return forward;
}

+ (NSArray<TGStoryForward *> *)forwardsOfPublicForwards:(NSArray<TDPublicForward *> *)forwards {
	NSMutableArray<TGStoryForward *> *out = [NSMutableArray array];
	for (TDPublicForward *forward in forwards) {
		if (forward.kind == TDPublicForwardKindPublicForwardStory) {
			TGStoryItem *story = [TGStoryItem itemWithStory:((TDPublicForwardStory *)forward).story];
			if (story)
				[out addObject:[self forwardOfStory:story]];
			continue;
		}
		TGStoryForward *message = [self forwardOfMessage:((TDPublicForwardMessage *)forward).message];
		if (message)
			[out addObject:message];
	}
	return out;
}

@end

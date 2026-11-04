#import "TDLib.h"
#import "TGStoryService.h"
#import "TGStrings.h"

static TDError *TGStoryLinkFailure(void) {
	return [[TDError alloc] initWithCode:500 message:TGStr_Error_RequestDidNotFinish()];
}

@implementation TGStoryService

+ (void)openStory:(NSInteger)storyId inChat:(int64_t)chatId {
	[self openStoryWithStoryPosterChatId:chatId storyId:(int32_t)storyId completion:nil];
}

+ (void)closeStory:(NSInteger)storyId inChat:(int64_t)chatId {
	[self closeStoryWithStoryPosterChatId:chatId storyId:(int32_t)storyId completion:nil];
}

+ (void)resolveStoryLink:(NSString *)link completion:(void (^)(int64_t chatId, NSInteger storyId, TDError *_Nullable error))completion {
	if (!link.length) {
		completion(0, 0, TGStoryLinkFailure());
		return;
	}
	[self internalLinkTypeWithLink:link completion:^(TDInternalLinkType *type, TDError *error) {
		if (error != nil) {
			completion(0, 0, error);
			return;
		}
		if (type.kind != TDInternalLinkTypeKindInternalLinkTypeStory) {
			completion(0, 0, TGStoryLinkFailure());
			return;
		}
		TDInternalLinkTypeStory *story = (TDInternalLinkTypeStory *)type;
		int32_t storyId = story.storyId;
		[self publicChatWithUsername:story.storyPosterUsername completion:^(TDChat *chat, TDError *chatError) {
			if (chatError != nil) {
				completion(0, 0, chatError);
				return;
			}
			if (chat == nil) {
				completion(0, 0, TGStoryLinkFailure());
				return;
			}
			completion(chat.identifier, storyId, nil);
		}];
	}];
}

@end

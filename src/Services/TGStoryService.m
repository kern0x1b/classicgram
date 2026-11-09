#import "TDLib.h"
#import "TGMessageService.h"
#import "TGStoryService.h"
#import "TGStrings.h"

static TDError *TGStoryRequestFailure(void) {
	return [[TDError alloc] initWithCode:500 message:TGStr_Error_RequestDidNotFinish()];
}

static TDError *TGStoryMessageFailure(void) {
	return [[TDError alloc] initWithCode:400 message:@"MESSAGE_IS_NOT_STORY"];
}

@implementation TGStoryService

+ (void)resolveStoryLink:(NSString *)link completion:(void (^)(int64_t chatId, NSInteger storyId, TDError *_Nullable error))completion {
	if (!link.length) {
		completion(0, 0, TGStoryRequestFailure());
		return;
	}
	[self internalLinkTypeWithLink:link completion:^(TDInternalLinkType *type, TDError *error) {
		if (error != nil) {
			completion(0, 0, error);
			return;
		}
		if (type.kind != TDInternalLinkTypeKindInternalLinkTypeStory) {
			completion(0, 0, TGStoryRequestFailure());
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
				completion(0, 0, TGStoryRequestFailure());
				return;
			}
			completion(chat.identifier, storyId, nil);
		}];
	}];
}

+ (void)storyForMessageWithChatId:(int64_t)chatId messageId:(int64_t)messageId completion:(void (^)(TDStory *story, TDError *error))completion {
	[TGMessageService messageWithChatId:chatId messageId:messageId completion:^(TDMessage *message, TDError *messageError) {
		if (messageError != nil) {
			completion(nil, messageError);
			return;
		}
		if (![message.content isKindOfClass:[TDMessageStory class]]) {
			completion(nil, TGStoryMessageFailure());
			return;
		}
		TDMessageStory *content = (TDMessageStory *)message.content;
		[self storyWithPosterChatId:content.storyPosterChatId storyId:content.storyId completion:^(TDStory *story, TDError *storyError) {
			if (storyError != nil) {
				completion(nil, storyError);
				return;
			}
			if (story == nil) {
				completion(nil, TGStoryRequestFailure());
				return;
			}
			completion(story, nil);
		}];
	}];
}

@end

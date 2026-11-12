#import "TDLib.h"
#import "TGClient+TDSenders.h"
#import "TGMessageService.h"
#import "TGStoryService.h"
#import "TGStrings.h"

static TDError *TGStoryRequestFailure(void) {
	return [[TDError alloc] initWithCode:500 message:TGStr_Error_RequestDidNotFinish()];
}

static void TGStoryAlbumCompletion(TDStoryAlbum *album, TDError *error, void (^completion)(TDStoryAlbum *album, TDError *error)) {
	if (error != nil) {
		completion(nil, error);
		return;
	}
	if (album == nil || album.identifier == 0) {
		completion(nil, TGStoryRequestFailure());
		return;
	}
	completion(album, nil);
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
			completion(nil, TGStoryRequestFailure());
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

+ (void)activeStoriesWithChatId:(int64_t)chatId completion:(void (^)(TDChatActiveStories *active, TDError *error))completion {
	[[TGClient shared] tdGetChatActiveStoriesWithChatId:chatId completion:^(TDChatActiveStories *active, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		if (active == nil || active.list == nil) {
			completion(nil, TGStoryRequestFailure());
			return;
		}
		completion(active, nil);
	}];
}

+ (void)reportStoryWithStoryPosterChatId:(int64_t)chatId storyId:(NSInteger)storyId optionId:(NSData *)optionId text:(NSString *)text completion:(void (^)(TDReportStoryResult *result, TDError *error))completion {
	if (optionId == nil) {
		completion(nil, TGStoryRequestFailure());
		return;
	}
	[[TGClient shared] tdReportStoryWithStoryPosterChatId:chatId storyId:(int32_t)storyId optionId:optionId text:text completion:^(TDReportStoryResult *result, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		if (result == nil) {
			completion(nil, TGStoryRequestFailure());
			return;
		}
		completion(result, nil);
	}];
}

+ (void)createStoryAlbumWithChatId:(int64_t)chatId name:(NSString *)name storyIds:(NSArray *)storyIds completion:(void (^)(TDStoryAlbum *album, TDError *error))completion {
	[[TGClient shared] tdCreateStoryAlbumWithStoryPosterChatId:chatId name:name storyIds:storyIds completion:^(TDStoryAlbum *album, TDError *error) {
		TGStoryAlbumCompletion(album, error, completion);
	}];
}

+ (void)setStoryAlbumNameWithChatId:(int64_t)chatId storyAlbumId:(NSInteger)storyAlbumId name:(NSString *)name completion:(void (^)(TDStoryAlbum *album, TDError *error))completion {
	[[TGClient shared] tdSetStoryAlbumNameWithChatId:chatId storyAlbumId:(int32_t)storyAlbumId name:name completion:^(TDStoryAlbum *album, TDError *error) {
		TGStoryAlbumCompletion(album, error, completion);
	}];
}

+ (void)addStoryAlbumStoriesWithChatId:(int64_t)chatId storyAlbumId:(NSInteger)storyAlbumId storyIds:(NSArray *)storyIds completion:(void (^)(TDStoryAlbum *album, TDError *error))completion {
	[[TGClient shared] tdAddStoryAlbumStoriesWithChatId:chatId storyAlbumId:(int32_t)storyAlbumId storyIds:storyIds completion:^(TDStoryAlbum *album, TDError *error) {
		TGStoryAlbumCompletion(album, error, completion);
	}];
}

+ (void)removeStoryAlbumStoriesWithChatId:(int64_t)chatId storyAlbumId:(NSInteger)storyAlbumId storyIds:(NSArray *)storyIds completion:(void (^)(TDStoryAlbum *album, TDError *error))completion {
	[[TGClient shared] tdRemoveStoryAlbumStoriesWithChatId:chatId storyAlbumId:(int32_t)storyAlbumId storyIds:storyIds completion:^(TDStoryAlbum *album, TDError *error) {
		TGStoryAlbumCompletion(album, error, completion);
	}];
}

+ (void)reorderStoryAlbumStoriesWithChatId:(int64_t)chatId storyAlbumId:(NSInteger)storyAlbumId storyIds:(NSArray *)storyIds completion:(void (^)(TDStoryAlbum *album, TDError *error))completion {
	[[TGClient shared] tdReorderStoryAlbumStoriesWithChatId:chatId storyAlbumId:(int32_t)storyAlbumId storyIds:storyIds completion:^(TDStoryAlbum *album, TDError *error) {
		TGStoryAlbumCompletion(album, error, completion);
	}];
}

@end

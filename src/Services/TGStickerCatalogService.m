#import "TDLib.h"
#import "TGClient.h"
#import "TGClient+Gifs.h"
#import "TGStickerCatalogService.h"
#import "TGStickerDerivation.h"
#import "TGStrings.h"

static TDError *TGStickerCatalogUnknownError(void) {
	return [[TDError alloc] initWithCode:500 message:TGStr_Login_UnknownError()];
}

static void TGStickerCatalogGifSearchBotUserId(void (^completion)(NSNumber *_Nullable botUserId, TDError *_Nullable error)) {
	NSNumber *cached = [[TGClient shared] cachedGifSearchBotUserId];
	if (cached != nil) {
		completion(cached, nil);
		return;
	}
	[TGStickerCatalogService optionWithName:@"animation_search_bot_username" completion:^(TDOptionValue *option, TDError *error) {
		NSString *username = [option isKindOfClass:TDOptionValueString.class] ? ((TDOptionValueString *)option).value : nil;
		if (error != nil || username.length == 0) {
			completion(nil, TGStickerCatalogUnknownError());
			return;
		}
		[TGStickerCatalogService searchPublicChatWithUsername:username completion:^(TDChat *chat, TDError *chatError) {
			if (chatError != nil || ![chat.type isKindOfClass:TDChatTypePrivate.class]) {
				completion(nil, TGStickerCatalogUnknownError());
				return;
			}
			int64_t userId = ((TDChatTypePrivate *)chat.type).userId;
			if (userId <= 0) {
				completion(nil, TGStickerCatalogUnknownError());
				return;
			}
			[[TGClient shared] setCachedGifSearchBotUserId:userId];
			completion(@(userId), nil);
		}];
	}];
}

@implementation TGStickerCatalogService

+ (void)stickersForCustomEmojiIds:(NSArray<NSNumber *> *)customEmojiIds completion:(void (^)(NSArray<TDSticker *> *_Nullable stickers, TDError *_Nullable error))completion {
	if (!customEmojiIds.count) {
		completion(@[], nil);
		return;
	}
	[self customEmojiStickersWithCustomEmojiIds:customEmojiIds completion:^(TDStickers *result, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		completion(TGStickersInCustomEmojiIdOrder(result.stickers, customEmojiIds), nil);
	}];
}

+ (void)customEmojiStickerWithId:(int64_t)customEmojiId completion:(void (^)(TDSticker *_Nullable sticker, TDError *_Nullable error))completion {
	[self stickersForCustomEmojiIds:@[ @(customEmojiId) ] completion:^(NSArray<TDSticker *> *stickers, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		completion(stickers.firstObject, nil);
	}];
}

+ (void)defaultEmojiCategoriesWithCompletion:(void (^)(TDEmojiCategories *_Nullable result, TDError *_Nullable error))completion {
	[self emojiCategoriesWithType:[[TDEmojiCategoryTypeDefault alloc] init] completion:completion];
}

+ (void)emojiSuggestionsForText:(NSString *)text completion:(void (^)(NSArray<TDEmojiKeyword *> *_Nullable suggestions, TDError *_Nullable error))completion {
	[self searchEmojisWithText:text completion:^(TDEmojiKeywords *keywords, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		completion(TGStickerEmojiSuggestionEntries(keywords), nil);
	}];
}

+ (void)createStickerSetForUser:(int64_t)userId title:(NSString *)title name:(NSString *)name stickers:(NSArray<TDNewSticker *> *)stickers completion:(void (^)(TDStickerSet *_Nullable set, TDError *_Nullable error))completion {
	[self newStickerSetWithUserId:userId title:title name:name stickerType:TGStickerTypeRegular() stickers:stickers completion:completion];
}

+ (void)addStickerForUser:(int64_t)userId toSetNamed:(NSString *)name stickerFilePath:(NSString *)path emoji:(NSString *)emoji completion:(void (^)(TDError *_Nullable error))completion {
	[self addStickerToSetWithUserId:userId name:name sticker:TGStickerNewStickerObject(path, emoji) completion:^(TDOk *result, TDError *error) {
		completion(error);
	}];
}

+ (void)setThumbnailForStickerSetNamed:(NSString *)name userId:(int64_t)userId atPath:(NSString *)path completion:(void (^)(TDError *_Nullable error))completion {
	[self setStickerSetThumbnailWithUserId:userId name:name thumbnail:[[TDInputFileLocal alloc] initWithPath:path] format:[[TDStickerFormatWebp alloc] init] completion:^(TDOk *result, TDError *error) {
		completion(error);
	}];
}

+ (void)setPosition:(NSInteger)position forStickerWithFileId:(long long)fileId completion:(void (^)(TDError *_Nullable error))completion {
	[self setStickerPositionInSetWithSticker:TGInputFileWithId(fileId) position:(int32_t)position completion:^(TDOk *result, TDError *error) {
		completion(error);
	}];
}

+ (void)removeStickerWithFileId:(long long)fileId completion:(void (^)(TDError *_Nullable error))completion {
	[self removeStickerFromSetWithSticker:TGInputFileWithId(fileId) completion:^(TDOk *result, TDError *error) {
		completion(error);
	}];
}

+ (void)setEmoji:(NSString *)emoji forStickerWithFileId:(long long)fileId completion:(void (^)(TDError *_Nullable error))completion {
	[self setStickerEmojisWithSticker:TGInputFileWithId(fileId) emojis:emoji completion:^(TDOk *result, TDError *error) {
		completion(error);
	}];
}

+ (void)setKeywords:(NSArray<NSString *> *)keywords forStickerWithFileId:(long long)fileId completion:(void (^_Nullable)(TDError *_Nullable error))completion {
	[self setStickerKeywordsWithSticker:TGInputFileWithId(fileId) keywords:keywords completion:^(TDOk *result, TDError *error) {
		if (completion)
			completion(error);
	}];
}

+ (void)searchGifsWithQuery:(NSString *)query offset:(NSString *)offset completion:(void (^)(TDInlineQueryResults *_Nullable results, TDError *_Nullable error))completion {
	TGStickerCatalogGifSearchBotUserId(^(NSNumber *botUserId, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		[self inlineQueryResultsWithBotUserId:botUserId.longLongValue query:query offset:offset completion:completion];
	});
}

+ (void)saveGifWithFileId:(long long)fileId completion:(void (^)(TDError *_Nullable error))completion {
	if (fileId <= 0) {
		completion(TGStickerCatalogUnknownError());
		return;
	}
	[self addSavedAnimationWithAnimation:TGInputFileWithId(fileId) completion:^(TDOk *result, TDError *error) {
		completion(error);
	}];
}

+ (void)unsaveGifWithFileId:(long long)fileId completion:(void (^)(TDError *_Nullable error))completion {
	if (fileId <= 0) {
		completion(TGStickerCatalogUnknownError());
		return;
	}
	[self removeSavedAnimationWithAnimation:TGInputFileWithId(fileId) completion:^(TDOk *result, TDError *error) {
		completion(error);
	}];
}

@end

#import "TDLib.h"
#import "TGStickerCatalogService.h"
#import "TGStickerDerivation.h"

@implementation TGStickerCatalogService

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

@end

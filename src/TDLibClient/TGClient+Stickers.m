#import "TGClient+Private.h"
#import "TGClient+Stickers.h"
#import "TGClient+TypedAnswer.h"
#import "TGFlattenStickers.h"
#import "TGStickerDerivation.h"
#import "TDError.h"
#import "TDOk.h"
#import "TDText.h"
#import "TDEmojis.h"
#import "TDEmojiKeywords.h"
#import "TDEmojiCategories.h"
#import "TDEmojiCategoryType.h"
#import "TDEmojiCategoryTypeDefault.h"
#import "TDEmojiCategoryTypeRegularStickers.h"
#import "TDOutline.h"
#import "TDStickers.h"
#import "TDSticker.h"
#import "TDFile.h"
#import "TDStickerSet.h"
#import "TDStickerSets.h"
#import "TDStickerSetInfo.h"
#import "TDTrendingStickerSets.h"
#import "TDStickerType.h"
#import "TDStickerTypeRegular.h"
#import "TDStickerTypeMask.h"
#import "TDStickerTypeCustomEmoji.h"
#import "TDStickerFormatWebp.h"
#import "TDInputFile.h"
#import "TDInputFileId.h"
#import "TDInputFileLocal.h"
#import "TDNewSticker.h"
#import "TDCheckStickerSetNameResult.h"
#import "TDGetInstalledStickerSets.h"
#import "TDGetArchivedStickerSets.h"
#import "TDGetTrendingStickerSets.h"
#import "TDViewTrendingStickerSets.h"
#import "TDGetStickerSet.h"
#import "TDSearchStickerSet.h"
#import "TDChangeStickerSet.h"
#import "TDSearchInstalledStickerSets.h"
#import "TDSearchStickerSets.h"
#import "TDGetFavoriteStickers.h"
#import "TDAddFavoriteSticker.h"
#import "TDRemoveFavoriteSticker.h"
#import "TDAddRecentSticker.h"
#import "TDRemoveRecentSticker.h"
#import "TDClearRecentStickers.h"
#import "TDSearchStickers.h"
#import "TDGetStickers.h"
#import "TDGetAllStickerEmojis.h"
#import "TDSearchEmojis.h"
#import "TDGetKeywordEmojis.h"
#import "TDGetEmojiCategories.h"
#import "TDGetGreetingStickers.h"
#import "TDGetCustomEmojiStickers.h"
#import "TDGetAttachedStickerSets.h"
#import "TDGetStickerOutline.h"
#import "TDGetRecentStickers.h"
#import "TDReorderInstalledStickerSets.h"
#import "TDGetStickerSetName.h"
#import "TDGetPremiumStickers.h"
#import "TDGetOwnedStickerSets.h"
#import "TDGetSuggestedStickerSetName.h"
#import "TDCheckStickerSetName.h"
#import "TDCreateNewStickerSet.h"
#import "TDAddStickerToSet.h"
#import "TDRemoveStickerFromSet.h"
#import "TDSetStickerPositionInSet.h"
#import "TDSetStickerEmojis.h"
#import "TDSetStickerKeywords.h"
#import "TDSetStickerSetTitle.h"
#import "TDSetStickerSetThumbnail.h"
#import "TDDeleteStickerSet.h"

static const int32_t TGStickersFailureCode = 500;

static TDError *TGStickersFailure(NSString *reason) {
	NSString *message = [@"stickers " stringByAppendingString:reason];
	return [[TDError alloc] initWithCode:TGStickersFailureCode message:message];
}

static NSArray *TGStickerRawObjects(NSArray *objects) {
	NSMutableArray *raw = [NSMutableArray arrayWithCapacity:objects.count];
	for (TDObject *object in objects)
		[raw addObject:object.rawJSON];
	return raw;
}

static NSArray *TGStickersFlat(NSArray<TDSticker *> *stickers) {
	return TGFlattenStickers(TGStickerRawObjects(stickers));
}

static NSArray *TGStickerSetsFlat(NSArray<TDStickerSetInfo *> *sets) {
	NSMutableArray *out = [NSMutableArray array];
	for (TDStickerSetInfo *set in sets) {
		NSDictionary *flat = TGFlattenStickerSet(set.rawJSON);
		if (flat)
			[out addObject:flat];
	}
	return out;
}

static TDStickerType *TGStickerTypeRegular(void) {
	return [[TDStickerTypeRegular alloc] init];
}

static TDStickerType *TGStickerTypeCustomEmoji(void) {
	return [[TDStickerTypeCustomEmoji alloc] init];
}

static TDStickerType *TGStickerTypeMask(void) {
	return [[TDStickerTypeMask alloc] init];
}

static TDInputFile *TGInputFileWithId(long long fileId) {
	return [[TDInputFileId alloc] initWithIdentifier:(int32_t)fileId];
}

static TDNewSticker *TGNewStickerObject(NSString *path, NSString *emoji) {
	return [[TDNewSticker alloc] initWithSticker:[[TDInputFileLocal alloc] initWithPath:path]
										  format:[[TDStickerFormatWebp alloc] init]
										  emojis:emoji.length ? emoji : @"🙂"
									maskPosition:nil
										keywords:@[]];
}

@implementation TGClient (Stickers)

- (void)archivedStickerSetsOfType:(TDStickerType *)type
						fromSetId:(int64_t)offsetSetId
							limit:(NSInteger)limit
					   completion:(void (^ _Nullable)(NSArray *sets, NSInteger totalCount, TDError * _Nullable error))completion {
	if (limit <= 0)
		limit = 100;

	[self sendFunction:[[TDGetArchivedStickerSets alloc] initWithStickerType:type
														 offsetStickerSetId:offsetSetId
																	  limit:(int32_t)limit]
		typedCompletion:^(TDStickerSets *sets, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, 0, error);
				return;
			}
			completion(TGStickerSetsFlat(sets.sets), sets.totalCount, nil);
		}];
}

- (void)trendingStickerSetsOfType:(TDStickerType *)type
						   offset:(NSInteger)offset
							limit:(NSInteger)limit
					   completion:(void (^ _Nullable)(NSArray *sets, NSInteger totalCount, TDError * _Nullable error))completion {
	if (limit <= 0)
		limit = 20;

	[self sendFunction:[[TDGetTrendingStickerSets alloc] initWithStickerType:type
																	  offset:(int32_t)offset
																		limit:(int32_t)limit]
		typedCompletion:^(TDTrendingStickerSets *sets, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, 0, error);
				return;
			}
			completion(TGStickerSetsFlat(sets.sets), sets.totalCount, nil);
		}];
}

- (void)changeStickerSet:(int64_t)setId
			   installed:(BOOL)installed
				archived:(BOOL)archived
			  completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self sendFunction:[[TDChangeStickerSet alloc] initWithSetId:setId isInstalled:installed isArchived:archived]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)reorderStickerSetsOfType:(TDStickerType *)type
							 ids:(NSArray *)setIds
					  completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	NSMutableArray *ids = [NSMutableArray array];
	for (id item in setIds)
		[ids addObject:@([item longLongValue])];
	if (!ids.count) {
		if (completion)
			completion(TGStickersFailure(@"no sticker sets to reorder"));
		return;
	}

	[self sendFunction:[[TDReorderInstalledStickerSets alloc] initWithStickerType:type stickerSetIds:ids]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)installedStickerSetsWithCompletion:(void (^ _Nullable)(NSArray *sets))completion {
	[self sendFunction:[[TDGetInstalledStickerSets alloc] initWithStickerType:TGStickerTypeRegular()]
		typedCompletion:^(TDStickerSets *sets, TDError *error) {
			if (completion)
				completion(error ? nil : TGStickerSetsFlat(sets.sets));
		}];
}

- (void)installedEmojiStickerSetsWithCompletion:(void (^ _Nullable)(NSArray *sets))completion {
	[self sendFunction:[[TDGetInstalledStickerSets alloc] initWithStickerType:TGStickerTypeCustomEmoji()]
		typedCompletion:^(TDStickerSets *sets, TDError *error) {
			if (completion)
				completion(error ? nil : TGStickerSetsFlat(sets.sets));
		}];
}

- (void)installedMaskStickerSetsWithCompletion:(void (^ _Nullable)(NSArray *sets))completion {
	[self sendFunction:[[TDGetInstalledStickerSets alloc] initWithStickerType:TGStickerTypeMask()]
		typedCompletion:^(TDStickerSets *sets, TDError *error) {
			if (completion)
				completion(error ? nil : TGStickerSetsFlat(sets.sets));
		}];
}

- (void)archivedStickerSetsFromSetId:(int64_t)offsetSetId
							   limit:(NSInteger)limit
						  completion:(void (^ _Nullable)(NSArray *sets, NSInteger totalCount, TDError * _Nullable error))completion {
	[self archivedStickerSetsOfType:TGStickerTypeRegular() fromSetId:offsetSetId limit:limit completion:completion];
}

- (void)archivedEmojiStickerSetsFromSetId:(int64_t)offsetSetId
									limit:(NSInteger)limit
							   completion:(void (^ _Nullable)(NSArray *sets, NSInteger totalCount, TDError * _Nullable error))completion {
	[self archivedStickerSetsOfType:TGStickerTypeCustomEmoji() fromSetId:offsetSetId limit:limit completion:completion];
}

- (void)archivedMaskStickerSetsFromSetId:(int64_t)offsetSetId
								   limit:(NSInteger)limit
							  completion:(void (^ _Nullable)(NSArray *sets, NSInteger totalCount, TDError * _Nullable error))completion {
	[self archivedStickerSetsOfType:TGStickerTypeMask() fromSetId:offsetSetId limit:limit completion:completion];
}

- (void)trendingStickerSetsWithOffset:(NSInteger)offset
								limit:(NSInteger)limit
						   completion:(void (^ _Nullable)(NSArray *sets, NSInteger totalCount, TDError * _Nullable error))completion {
	[self trendingStickerSetsOfType:TGStickerTypeRegular() offset:offset limit:limit completion:completion];
}

- (void)trendingEmojiStickerSetsWithOffset:(NSInteger)offset
									 limit:(NSInteger)limit
								completion:(void (^ _Nullable)(NSArray *sets, NSInteger totalCount, TDError * _Nullable error))completion {
	[self trendingStickerSetsOfType:TGStickerTypeCustomEmoji() offset:offset limit:limit completion:completion];
}

- (void)markTrendingStickerSetsViewed:(NSArray *)setIds {
	NSMutableArray *ids = [NSMutableArray array];
	for (id item in setIds)
		[ids addObject:@([item longLongValue])];
	if (!ids.count)
		return;

	[self sendFunction:[[TDViewTrendingStickerSets alloc] initWithStickerSetIds:ids] typedCompletion:nil];
}

- (void)stickerSetWithId:(int64_t)setId completion:(void (^ _Nullable)(NSDictionary *set))completion {
	[self sendFunction:[[TDGetStickerSet alloc] initWithSetId:setId]
		typedCompletion:^(TDStickerSet *set, TDError *error) {
			if (completion)
				completion(error ? nil : TGFlattenStickerSet(set.rawJSON));
		}];
}

- (void)stickerSetWithName:(NSString *)name completion:(void (^ _Nullable)(NSDictionary *set))completion {
	if (!name.length) {
		if (completion)
			completion(nil);
		return;
	}

	[self sendFunction:[[TDSearchStickerSet alloc] initWithName:name ignoreCache:NO]
		typedCompletion:^(TDStickerSet *set, TDError *error) {
			if (completion)
				completion(error ? nil : TGFlattenStickerSet(set.rawJSON));
		}];
}

- (void)installStickerSet:(int64_t)setId completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self changeStickerSet:setId installed:YES archived:NO completion:completion];
}

- (void)uninstallStickerSet:(int64_t)setId completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self changeStickerSet:setId installed:NO archived:NO completion:completion];
}

- (void)archiveStickerSet:(int64_t)setId completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self changeStickerSet:setId installed:NO archived:YES completion:completion];
}

- (void)searchInstalledStickerSets:(NSString *)query
							 limit:(NSInteger)limit
						completion:(void (^ _Nullable)(NSArray *sets))completion {
	if (limit <= 0)
		limit = 50;

	[self sendFunction:[[TDSearchInstalledStickerSets alloc] initWithStickerType:TGStickerTypeRegular()
																			query:query
																			limit:(int32_t)limit]
		typedCompletion:^(TDStickerSets *sets, TDError *error) {
			if (completion)
				completion(error ? nil : TGStickerSetsFlat(sets.sets));
		}];
}

- (void)searchStickerSets:(NSString *)query completion:(void (^ _Nullable)(NSArray *sets))completion {
	[self sendFunction:[[TDSearchStickerSets alloc] initWithStickerType:TGStickerTypeRegular() query:query]
		typedCompletion:^(TDStickerSets *sets, TDError *error) {
			if (completion)
				completion(error ? nil : TGStickerSetsFlat(sets.sets));
		}];
}

- (void)favoriteStickersWithCompletion:(void (^ _Nullable)(NSArray *stickers))completion {
	[self sendFunction:[[TDGetFavoriteStickers alloc] init]
		typedCompletion:^(TDStickers *stickers, TDError *error) {
			if (completion)
				completion(error ? nil : TGStickersFlat(stickers.stickers));
		}];
}

- (void)addFavoriteStickerWithFileId:(long long)fileId completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self sendFunction:[[TDAddFavoriteSticker alloc] initWithSticker:TGInputFileWithId(fileId)]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)removeFavoriteStickerWithFileId:(long long)fileId completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self sendFunction:[[TDRemoveFavoriteSticker alloc] initWithSticker:TGInputFileWithId(fileId)]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)addRecentStickerWithFileId:(long long)fileId {
	[self sendFunction:[[TDAddRecentSticker alloc] initWithIsAttached:NO sticker:TGInputFileWithId(fileId)]
		typedCompletion:nil];
}

- (void)removeRecentStickerWithFileId:(long long)fileId {
	[self sendFunction:[[TDRemoveRecentSticker alloc] initWithIsAttached:NO sticker:TGInputFileWithId(fileId)]
		typedCompletion:nil];
}

- (void)clearRecentStickers {
	[self sendFunction:[[TDClearRecentStickers alloc] initWithIsAttached:NO] typedCompletion:nil];
}

- (void)searchStickersByEmoji:(NSString *)emoji
						query:(NSString *)query
						limit:(NSInteger)limit
				   completion:(void (^ _Nullable)(NSArray *stickers))completion {
	if (limit <= 0)
		limit = 50;

	[self sendFunction:[[TDSearchStickers alloc] initWithStickerType:TGStickerTypeRegular()
															  emojis:emoji
															   query:query
												  inputLanguageCodes:@[]
															  offset:0
															   limit:(int32_t)limit]
		typedCompletion:^(TDStickers *stickers, TDError *error) {
			if (completion)
				completion(error ? nil : TGStickersFlat(stickers.stickers));
		}];
}

- (void)installedStickersMatching:(NSString *)query
							limit:(NSInteger)limit
					   completion:(void (^ _Nullable)(NSArray *stickers))completion {
	if (limit <= 0)
		limit = 50;

	[self sendFunction:[[TDGetStickers alloc] initWithStickerType:TGStickerTypeRegular()
															query:query
															limit:(int32_t)limit
														   chatId:0]
		typedCompletion:^(TDStickers *stickers, TDError *error) {
			if (completion)
				completion(error ? nil : TGStickersFlat(stickers.stickers));
		}];
}

- (void)allStickerEmojisForQuery:(NSString *)query
					  completion:(void (^ _Nullable)(NSArray *emojis))completion {
	[self sendFunction:[[TDGetAllStickerEmojis alloc] initWithStickerType:TGStickerTypeRegular()
																	query:query
																   chatId:0
													  returnOnlyMainEmoji:YES]
		typedCompletion:^(TDEmojis *emojis, TDError *error) {
			if (completion)
				completion(error ? nil : emojis.emojis);
		}];
}

- (void)emojiSuggestionsForText:(NSString *)text
					 completion:(void (^ _Nullable)(NSArray *suggestions))completion {
	if (!text.length) {
		if (completion)
			completion(@[]);
		return;
	}

	[self sendFunction:[[TDSearchEmojis alloc] initWithText:text inputLanguageCodes:@[]]
		typedCompletion:^(TDEmojiKeywords *keywords, TDError *error) {
			if (completion)
				completion(error ? nil : TGStickerEmojiSuggestionEntries(keywords));
		}];
}

- (void)keywordEmojisForText:(NSString *)text
				  completion:(void (^ _Nullable)(NSArray *emojis))completion {
	[self sendFunction:[[TDGetKeywordEmojis alloc] initWithText:text inputLanguageCodes:@[]]
		typedCompletion:^(TDEmojis *emojis, TDError *error) {
			if (completion)
				completion(error ? nil : emojis.emojis);
		}];
}

- (void)emojiCategoriesForStickers:(BOOL)forStickers
						completion:(void (^ _Nullable)(NSArray *categories))completion {
	TDEmojiCategoryType *type = forStickers ? [[TDEmojiCategoryTypeRegularStickers alloc] init]
											: [[TDEmojiCategoryTypeDefault alloc] init];

	[self sendFunction:[[TDGetEmojiCategories alloc] initWithType:type]
		typedCompletion:^(TDEmojiCategories *categories, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDEmojiCategory *category in categories.categories)
				[out addObject:TGStickerEmojiCategoryEntry(category)];
			completion(out);
		}];
}

- (void)greetingStickersWithCompletion:(void (^ _Nullable)(NSArray *stickers))completion {
	[self sendFunction:[[TDGetGreetingStickers alloc] init]
		typedCompletion:^(TDStickers *stickers, TDError *error) {
			if (completion)
				completion(error ? nil : TGStickersFlat(stickers.stickers));
		}];
}

- (void)customEmojiStickersWithIds:(NSArray *)customEmojiIds
						completion:(void (^ _Nullable)(NSArray *stickers))completion {
	NSMutableArray *ids = [NSMutableArray array];
	for (id item in customEmojiIds)
		[ids addObject:@([item longLongValue])];

	if (!ids.count) {
		if (completion)
			completion(@[]);
		return;
	}

	[self sendFunction:[[TDGetCustomEmojiStickers alloc] initWithCustomEmojiIds:ids]
		typedCompletion:^(TDStickers *stickers, TDError *error) {
			if (completion)
				completion(error ? nil : TGStickersFlat(stickers.stickers));
		}];
}

- (void)attachedStickerSetsForFileId:(long long)fileId
						  completion:(void (^ _Nullable)(NSArray *sets))completion {
	[self sendFunction:[[TDGetAttachedStickerSets alloc] initWithFileId:(int32_t)fileId]
		typedCompletion:^(TDStickerSets *sets, TDError *error) {
			if (completion)
				completion(error ? nil : TGStickerSetsFlat(sets.sets));
		}];
}

- (void)stickerOutlineForFileId:(long long)fileId
					 completion:(void (^ _Nullable)(NSArray *paths))completion {
	[self sendFunction:[[TDGetStickerOutline alloc] initWithStickerFileId:(int32_t)fileId
														forAnimatedEmoji:NO
										  forClickedAnimatedEmojiMessage:NO]
		typedCompletion:^(TDOutline *outline, TDError *error) {
			if (completion)
				completion(error ? nil : TGStickerOutlinePaths(outline));
		}];
}

- (void)recentStickersAttached:(BOOL)attached
					completion:(void (^ _Nullable)(NSArray *stickers))completion {
	[self sendFunction:[[TDGetRecentStickers alloc] initWithIsAttached:attached]
		typedCompletion:^(TDStickers *stickers, TDError *error) {
			if (completion)
				completion(error ? nil : TGStickersFlat(stickers.stickers));
		}];
}

- (void)searchInstalledMaskStickerSets:(NSString *)query
								 limit:(NSInteger)limit
							completion:(void (^ _Nullable)(NSArray *sets))completion {
	if (limit <= 0)
		limit = 50;

	[self sendFunction:[[TDSearchInstalledStickerSets alloc] initWithStickerType:TGStickerTypeMask()
																			query:query
																			limit:(int32_t)limit]
		typedCompletion:^(TDStickerSets *sets, TDError *error) {
			if (completion)
				completion(error ? nil : TGStickerSetsFlat(sets.sets));
		}];
}

- (void)searchEmojiStickerSets:(NSString *)query
					completion:(void (^ _Nullable)(NSArray *sets))completion {
	[self sendFunction:[[TDSearchStickerSets alloc] initWithStickerType:TGStickerTypeCustomEmoji() query:query]
		typedCompletion:^(TDStickerSets *sets, TDError *error) {
			if (completion)
				completion(error ? nil : TGStickerSetsFlat(sets.sets));
		}];
}

- (void)reorderInstalledStickerSets:(NSArray *)setIds
						 completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self reorderStickerSetsOfType:TGStickerTypeRegular() ids:setIds completion:completion];
}

- (void)reorderInstalledEmojiStickerSets:(NSArray *)setIds
							  completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self reorderStickerSetsOfType:TGStickerTypeCustomEmoji() ids:setIds completion:completion];
}

- (void)reorderInstalledMaskStickerSets:(NSArray *)setIds
							 completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self reorderStickerSetsOfType:TGStickerTypeMask() ids:setIds completion:completion];
}

- (void)isStickerFavoriteWithFileId:(long long)fileId
						 completion:(void (^ _Nullable)(BOOL favorite, TDError * _Nullable error))completion {
	[self sendFunction:[[TDGetFavoriteStickers alloc] init]
		typedCompletion:^(TDStickers *stickers, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(NO, error);
				return;
			}
			BOOL found = NO;
			for (TDSticker *item in stickers.stickers) {
				if ((long long) item.sticker.identifier == fileId) {
					found = YES;
					break;
				}
			}
			completion(found, nil);
		}];
}

- (void)stickerSetNameForId:(int64_t)setId
				 completion:(void (^ _Nullable)(NSString * _Nullable name, TDError * _Nullable error))completion {
	[self sendFunction:[[TDGetStickerSetName alloc] initWithSetId:setId]
		typedCompletion:^(TDText *text, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(text.text.length ? text.text : nil, nil);
		}];
}

- (void)premiumStickersWithLimit:(NSInteger)limit
					  completion:(void (^ _Nullable)(NSArray *stickers))completion {
	if (limit <= 0)
		limit = 50;
	if (limit > 100)
		limit = 100;

	[self sendFunction:[[TDGetPremiumStickers alloc] initWithLimit:(int32_t)limit]
		typedCompletion:^(TDStickers *stickers, TDError *error) {
			if (completion)
				completion(error ? nil : TGStickersFlat(stickers.stickers));
		}];
}

- (void)stickersFromSetId:(int64_t)setId
				   offset:(NSInteger)offset
					limit:(NSInteger)limit
			   completion:(void (^ _Nullable)(NSArray *stickers, NSInteger totalCount, TDError * _Nullable error))completion {
	if (limit <= 0)
		limit = 40;
	if (offset < 0)
		offset = 0;

	[self sendFunction:[[TDGetStickerSet alloc] initWithSetId:setId]
		typedCompletion:^(TDStickerSet *set, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, 0, error);
				return;
			}
			NSArray<TDSticker *> *all = set.stickers;
			NSInteger total = (NSInteger) all.count;
			if (offset >= total) {
				completion(@[], total, nil);
				return;
			}
			NSInteger length = total - offset;
			if (length > limit)
				length = limit;
			NSRange range = NSMakeRange((NSUInteger) offset, (NSUInteger) length);
			completion(TGStickersFlat([all subarrayWithRange:range]), total, nil);
		}];
}

#pragma mark - authoring owned sticker sets

- (void)ownedStickerSetsFromSetId:(int64_t)offsetSetId
							limit:(NSInteger)limit
					   completion:(void (^ _Nullable)(NSArray *sets, NSInteger totalCount, TDError * _Nullable error))completion {
	if (limit <= 0 || limit > 100)
		limit = 100;

	[self sendFunction:[[TDGetOwnedStickerSets alloc] initWithOffsetStickerSetId:offsetSetId limit:(int32_t)limit]
		typedCompletion:^(TDStickerSets *sets, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, 0, error);
				return;
			}
			completion(TGStickerSetsFlat(sets.sets), sets.totalCount, nil);
		}];
}

- (void)suggestedStickerSetNameForTitle:(NSString *)title
							 completion:(void (^ _Nullable)(NSString *name))completion {
	[self sendFunction:[[TDGetSuggestedStickerSetName alloc] initWithTitle:title]
		typedCompletion:^(TDText *text, TDError *error) {
			if (completion)
				completion(error ? nil : text.text);
		}];
}

- (void)checkStickerSetNameAvailability:(NSString *)name
							 completion:(void (^ _Nullable)(TDCheckStickerSetNameResult * _Nullable result, TDError * _Nullable error))completion {
	[self sendFunction:[[TDCheckStickerSetName alloc] initWithName:name]
		typedCompletion:^(TDCheckStickerSetNameResult *result, TDError *error) {
			if (completion)
				completion(result, error);
		}];
}

- (void)createStickerSetForUser:(int64_t)userId
						  title:(NSString *)title
						   name:(NSString *)name
					   stickers:(NSArray *)stickers
					 completion:(void (^ _Nullable)(NSDictionary *set, TDError * _Nullable error))completion {
	NSMutableArray *newStickers = [NSMutableArray arrayWithCapacity:stickers.count];
	for (NSDictionary *sticker in stickers)
		[newStickers addObject:TGNewStickerObject(sticker[@"path"], sticker[@"emoji"])];

	[self sendFunction:[[TDCreateNewStickerSet alloc] initWithUserId:userId
															   title:title
																name:name
														 stickerType:TGStickerTypeRegular()
													 needsRepainting:NO
															stickers:newStickers
															  source:@""]
		typedCompletion:^(TDStickerSet *set, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGFlattenStickerSet(set.rawJSON), nil);
		}];
}

- (void)addStickerForUser:(int64_t)userId
			   toSetNamed:(NSString *)name
		  stickerFilePath:(NSString *)path
					emoji:(NSString *)emoji
			   completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self sendFunction:[[TDAddStickerToSet alloc] initWithUserId:userId
															name:name
														 sticker:TGNewStickerObject(path, emoji)]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)removeStickerWithFileId:(long long)fileId
					 completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self sendFunction:[[TDRemoveStickerFromSet alloc] initWithSticker:TGInputFileWithId(fileId)]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)setPosition:(NSInteger)position
	forStickerWithFileId:(long long)fileId
			  completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self sendFunction:[[TDSetStickerPositionInSet alloc] initWithSticker:TGInputFileWithId(fileId)
																 position:(int32_t)position]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)setEmoji:(NSString *)emoji
	forStickerWithFileId:(long long)fileId
			  completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self sendFunction:[[TDSetStickerEmojis alloc] initWithSticker:TGInputFileWithId(fileId) emojis:emoji]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)setKeywords:(NSArray *)keywords
	forStickerWithFileId:(long long)fileId
			  completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self sendFunction:[[TDSetStickerKeywords alloc] initWithSticker:TGInputFileWithId(fileId) keywords:keywords]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)renameStickerSetNamed:(NSString *)name
						title:(NSString *)title
				   completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self sendFunction:[[TDSetStickerSetTitle alloc] initWithName:name title:title]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)setThumbnailForStickerSetNamed:(NSString *)name
								userId:(int64_t)userId
								atPath:(NSString *)path
							completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self sendFunction:[[TDSetStickerSetThumbnail alloc] initWithUserId:userId
																   name:name
															  thumbnail:[[TDInputFileLocal alloc] initWithPath:path]
																 format:[[TDStickerFormatWebp alloc] init]]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)deleteStickerSetNamed:(NSString *)name
				   completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self sendFunction:[[TDDeleteStickerSet alloc] initWithName:name]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

@end

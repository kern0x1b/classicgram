#import "TGClient.h"

@class TDCheckStickerSetNameResult;
@class TDEmojiCategory;
@class TDError;
@class TDNewSticker;
@class TDStickerSet;

NS_ASSUME_NONNULL_BEGIN

@interface TGClient (Stickers)

- (void)installedStickerSetsWithCompletion:(void (^ _Nullable)(NSArray *sets))completion;

- (void)installedEmojiStickerSetsWithCompletion:(void (^ _Nullable)(NSArray *sets))completion;

- (void)archivedStickerSetsFromSetId:(int64_t)offsetSetId
							   limit:(NSInteger)limit
						  completion:(void (^ _Nullable)(NSArray *sets, NSInteger totalCount, TDError * _Nullable error))completion;

- (void)trendingStickerSetsWithOffset:(NSInteger)offset
								limit:(NSInteger)limit
						   completion:(void (^ _Nullable)(NSArray *sets, NSInteger totalCount, TDError * _Nullable error))completion;

- (void)markTrendingStickerSetsViewed:(NSArray *)setIds;

- (void)stickerSetWithId:(int64_t)setId completion:(void (^_Nullable)(TDStickerSet *_Nullable set))completion;

- (void)stickerSetWithName:(NSString *)name completion:(void (^_Nullable)(TDStickerSet *_Nullable set))completion;

- (void)installStickerSet:(int64_t)setId completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)uninstallStickerSet:(int64_t)setId completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)archiveStickerSet:(int64_t)setId completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)searchInstalledStickerSets:(NSString *)query
							 limit:(NSInteger)limit
						completion:(void (^ _Nullable)(NSArray *sets))completion;

- (void)searchStickerSets:(NSString *)query completion:(void (^ _Nullable)(NSArray *sets))completion;

- (void)favoriteStickersWithCompletion:(void (^ _Nullable)(NSArray *stickers))completion;

- (void)addFavoriteStickerWithFileId:(long long)fileId completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)removeFavoriteStickerWithFileId:(long long)fileId completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)addRecentStickerWithFileId:(long long)fileId;

- (void)removeRecentStickerWithFileId:(long long)fileId;

- (void)clearRecentStickers;

- (void)searchStickersByEmoji:(NSString *)emoji
						query:(NSString *)query
						limit:(NSInteger)limit
				   completion:(void (^ _Nullable)(NSArray *stickers))completion;

- (void)installedStickersMatching:(NSString *)query
							limit:(NSInteger)limit
					   completion:(void (^ _Nullable)(NSArray *stickers))completion;

- (void)allStickerEmojisForQuery:(NSString *)query
					  completion:(void (^ _Nullable)(NSArray *emojis))completion;

- (void)emojiSuggestionsForText:(NSString *)text
					 completion:(void (^ _Nullable)(NSArray *suggestions))completion;

- (void)keywordEmojisForText:(NSString *)text
				  completion:(void (^ _Nullable)(NSArray *emojis))completion;

- (void)emojiCategoriesForStickers:(BOOL)forStickers
						completion:(void (^_Nullable)(NSArray<TDEmojiCategory *> *categories))completion;

- (void)greetingStickersWithCompletion:(void (^ _Nullable)(NSArray *stickers))completion;

- (void)customEmojiStickersWithIds:(NSArray *)customEmojiIds
						completion:(void (^ _Nullable)(NSArray *stickers))completion;

- (void)attachedStickerSetsForFileId:(long long)fileId
						  completion:(void (^ _Nullable)(NSArray *sets))completion;

- (void)recentStickersAttached:(BOOL)attached
					completion:(void (^ _Nullable)(NSArray *stickers))completion;

- (void)installedMaskStickerSetsWithCompletion:(void (^ _Nullable)(NSArray *sets))completion;

- (void)archivedEmojiStickerSetsFromSetId:(int64_t)offsetSetId
									limit:(NSInteger)limit
							   completion:(void (^ _Nullable)(NSArray *sets, NSInteger totalCount, TDError * _Nullable error))completion;

- (void)archivedMaskStickerSetsFromSetId:(int64_t)offsetSetId
								   limit:(NSInteger)limit
							  completion:(void (^ _Nullable)(NSArray *sets, NSInteger totalCount, TDError * _Nullable error))completion;

- (void)trendingEmojiStickerSetsWithOffset:(NSInteger)offset
									 limit:(NSInteger)limit
								completion:(void (^ _Nullable)(NSArray *sets, NSInteger totalCount, TDError * _Nullable error))completion;

- (void)searchInstalledMaskStickerSets:(NSString *)query
								 limit:(NSInteger)limit
							completion:(void (^ _Nullable)(NSArray *sets))completion;

- (void)searchEmojiStickerSets:(NSString *)query
					completion:(void (^ _Nullable)(NSArray *sets))completion;

- (void)reorderInstalledStickerSets:(NSArray *)setIds
						 completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)reorderInstalledEmojiStickerSets:(NSArray *)setIds
							  completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)reorderInstalledMaskStickerSets:(NSArray *)setIds
							 completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)isStickerFavoriteWithFileId:(long long)fileId
						 completion:(void (^ _Nullable)(BOOL favorite, TDError * _Nullable error))completion;

- (void)stickerSetNameForId:(int64_t)setId
				 completion:(void (^ _Nullable)(NSString * _Nullable name, TDError * _Nullable error))completion;

- (void)premiumStickersWithLimit:(NSInteger)limit
					  completion:(void (^ _Nullable)(NSArray *stickers))completion;

- (void)stickersFromSetId:(int64_t)setId
				   offset:(NSInteger)offset
					limit:(NSInteger)limit
			   completion:(void (^ _Nullable)(NSArray *stickers, NSInteger totalCount, TDError * _Nullable error))completion;

- (void)stickerOutlineForFileId:(long long)fileId
					 completion:(void (^ _Nullable)(NSArray *paths))completion;

#pragma mark - authoring owned sticker sets

- (void)ownedStickerSetsFromSetId:(int64_t)offsetSetId
							limit:(NSInteger)limit
					   completion:(void (^ _Nullable)(NSArray *sets, NSInteger totalCount, TDError * _Nullable error))completion;

- (void)suggestedStickerSetNameForTitle:(NSString *)title
							 completion:(void (^ _Nullable)(NSString *name))completion;

- (void)checkStickerSetNameAvailability:(NSString *)name
							 completion:(void (^ _Nullable)(TDCheckStickerSetNameResult * _Nullable result, TDError * _Nullable error))completion;

- (void)createStickerSetForUser:(int64_t)userId
						  title:(NSString *)title
						   name:(NSString *)name
					   stickers:(NSArray<TDNewSticker *> *)stickers
					 completion:(void (^_Nullable)(TDStickerSet *_Nullable set, TDError *_Nullable error))completion;

- (void)addStickerForUser:(int64_t)userId
			   toSetNamed:(NSString *)name
		  stickerFilePath:(NSString *)path
					emoji:(NSString *)emoji
			   completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)removeStickerWithFileId:(long long)fileId
					 completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)setPosition:(NSInteger)position
	forStickerWithFileId:(long long)fileId
			  completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)setEmoji:(NSString *)emoji
	forStickerWithFileId:(long long)fileId
			  completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)setKeywords:(NSArray *)keywords
	forStickerWithFileId:(long long)fileId
			  completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)renameStickerSetNamed:(NSString *)name
						title:(NSString *)title
				   completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)setThumbnailForStickerSetNamed:(NSString *)name
								userId:(int64_t)userId
								atPath:(NSString *)path
							completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)deleteStickerSetNamed:(NSString *)name
				   completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

@end

NS_ASSUME_NONNULL_END

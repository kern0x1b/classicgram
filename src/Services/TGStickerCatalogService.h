#import <Foundation/Foundation.h>

#import "TGStickerSuggestMode.h"

@class TDEmojiCategories;
@class TDEmojiKeyword;
@class TDError;
@class TDInlineQueryResults;
@class TDNewSticker;
@class TDSticker;
@class TDStickerSet;

@interface TGStickerCatalogService : NSObject

+ (void)stickersForCustomEmojiIds:(NSArray<NSNumber *> *)customEmojiIds completion:(void (^)(NSArray<TDSticker *> *_Nullable stickers, TDError *_Nullable error))completion;
+ (void)customEmojiStickerWithId:(int64_t)customEmojiId completion:(void (^)(TDSticker *_Nullable sticker, TDError *_Nullable error))completion;
+ (void)defaultEmojiCategoriesWithCompletion:(void (^)(TDEmojiCategories *_Nullable result, TDError *_Nullable error))completion;
+ (void)emojiSuggestionsForText:(NSString *)text completion:(void (^)(NSArray<TDEmojiKeyword *> *_Nullable suggestions, TDError *_Nullable error))completion;
+ (void)createStickerSetForUser:(int64_t)userId title:(NSString *)title name:(NSString *)name stickers:(NSArray<TDNewSticker *> *)stickers completion:(void (^)(TDStickerSet *_Nullable set, TDError *_Nullable error))completion;
+ (void)addStickerForUser:(int64_t)userId toSetNamed:(NSString *)name stickerFilePath:(NSString *)path emoji:(NSString *)emoji completion:(void (^)(TDError *_Nullable error))completion;
+ (void)setThumbnailForStickerSetNamed:(NSString *)name userId:(int64_t)userId atPath:(NSString *)path completion:(void (^)(TDError *_Nullable error))completion;
+ (void)setPosition:(NSInteger)position forStickerWithFileId:(long long)fileId completion:(void (^)(TDError *_Nullable error))completion;
+ (void)removeStickerWithFileId:(long long)fileId completion:(void (^)(TDError *_Nullable error))completion;
+ (void)setEmoji:(NSString *)emoji forStickerWithFileId:(long long)fileId completion:(void (^)(TDError *_Nullable error))completion;
+ (void)setKeywords:(NSArray<NSString *> *)keywords forStickerWithFileId:(long long)fileId completion:(void (^_Nullable)(TDError *_Nullable error))completion;
+ (void)searchGifsWithQuery:(NSString *)query offset:(NSString *)offset completion:(void (^)(TDInlineQueryResults *_Nullable results, TDError *_Nullable error))completion;
+ (void)saveGifWithFileId:(long long)fileId completion:(void (^)(TDError *_Nullable error))completion;
+ (void)unsaveGifWithFileId:(long long)fileId completion:(void (^)(TDError *_Nullable error))completion;

@end

#import "TGStickerCatalogService+Facade.h"

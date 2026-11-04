#import <Foundation/Foundation.h>

#import "TGStickerSuggestMode.h"

@class TDEmojiCategories;
@class TDEmojiKeyword;
@class TDError;
@class TDNewSticker;
@class TDStickerSet;

@interface TGStickerCatalogService : NSObject

+ (void)defaultEmojiCategoriesWithCompletion:(void (^)(TDEmojiCategories *_Nullable result, TDError *_Nullable error))completion;
+ (void)emojiSuggestionsForText:(NSString *)text completion:(void (^)(NSArray<TDEmojiKeyword *> *_Nullable suggestions, TDError *_Nullable error))completion;
+ (void)createStickerSetForUser:(int64_t)userId title:(NSString *)title name:(NSString *)name stickers:(NSArray<TDNewSticker *> *)stickers completion:(void (^)(TDStickerSet *_Nullable set, TDError *_Nullable error))completion;
+ (void)addStickerForUser:(int64_t)userId toSetNamed:(NSString *)name stickerFilePath:(NSString *)path emoji:(NSString *)emoji completion:(void (^)(TDError *_Nullable error))completion;
+ (void)setThumbnailForStickerSetNamed:(NSString *)name userId:(int64_t)userId atPath:(NSString *)path completion:(void (^)(TDError *_Nullable error))completion;

@end

#import "TGStickerCatalogService+Facade.h"

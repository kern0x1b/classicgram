#import <Foundation/Foundation.h>

#import "TGStickerSuggestMode.h"

@class TDEmojiCategories;
@class TDEmojiKeyword;
@class TDError;

@interface TGStickerCatalogService : NSObject

+ (void)defaultEmojiCategoriesWithCompletion:(void (^)(TDEmojiCategories *_Nullable result, TDError *_Nullable error))completion;
+ (void)emojiSuggestionsForText:(NSString *)text completion:(void (^)(NSArray<TDEmojiKeyword *> *_Nullable suggestions, TDError *_Nullable error))completion;

@end

#import "TGStickerCatalogService+Facade.h"

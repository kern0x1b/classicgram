#import <Foundation/Foundation.h>

#import "TGStickerSuggestMode.h"

@class TDEmojiKeyword;
@class TDError;

@interface TGStickerCatalogService : NSObject

+ (void)emojiSuggestionsForText:(NSString *)text completion:(void (^)(NSArray<TDEmojiKeyword *> *_Nullable suggestions, TDError *_Nullable error))completion;

@end

#import "TGStickerCatalogService+Facade.h"

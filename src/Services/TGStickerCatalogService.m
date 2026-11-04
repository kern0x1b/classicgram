#import "TDLib.h"
#import "TGStickerCatalogService.h"
#import "TGStickerDerivation.h"

@implementation TGStickerCatalogService

+ (void)emojiSuggestionsForText:(NSString *)text completion:(void (^)(NSArray<TDEmojiKeyword *> *_Nullable suggestions, TDError *_Nullable error))completion {
	[self searchEmojisWithText:text completion:^(TDEmojiKeywords *keywords, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		completion(TGStickerEmojiSuggestionEntries(keywords), nil);
	}];
}

@end

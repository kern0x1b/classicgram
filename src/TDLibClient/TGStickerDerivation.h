#import <Foundation/Foundation.h>

@class TDOutline;
@class TDEmojiCategory;
@class TDEmojiKeywords;

NS_ASSUME_NONNULL_BEGIN

NSArray *TGStickerOutlinePaths(TDOutline *outline);
NSDictionary *TGStickerEmojiCategoryEntry(TDEmojiCategory *category);
NSArray *TGStickerEmojiSuggestionEntries(TDEmojiKeywords *keywords);

NS_ASSUME_NONNULL_END

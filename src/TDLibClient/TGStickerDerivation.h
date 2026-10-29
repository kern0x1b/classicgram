#import <Foundation/Foundation.h>

@class TDOutline;
@class TDEmojiCategory;
@class TDEmojiKeywords;
@class TDSticker;
@class TDThumbnail;
@class TDNewSticker;

NS_ASSUME_NONNULL_BEGIN

TDNewSticker *TGStickerNewStickerObject(NSString *path, NSString *emoji);

int64_t TGStickerFileId(TDSticker *sticker);
int64_t TGStickerThumbId(TDSticker *sticker);
NSString *TGStickerUniqueId(TDSticker *sticker);
NSString *TGStickerThumbUniqueId(TDSticker *sticker);
BOOL TGStickerIsAnimated(TDSticker *sticker);
BOOL TGStickerIsVideo(TDSticker *sticker);
int64_t TGStickerCustomEmojiId(TDSticker *sticker);

int64_t TGStickerThumbnailFileId(TDThumbnail *_Nullable thumbnail);
NSString *TGStickerThumbnailUniqueId(TDThumbnail *_Nullable thumbnail);

NSArray *TGStickerOutlinePaths(TDOutline *outline);
NSArray<NSString *> *TGStickerEmojiCategoryEmojis(TDEmojiCategory *category);
NSArray *TGStickerEmojiSuggestionEntries(TDEmojiKeywords *keywords);

NS_ASSUME_NONNULL_END

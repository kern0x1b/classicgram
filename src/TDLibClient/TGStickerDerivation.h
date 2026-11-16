#import <Foundation/Foundation.h>

@class TDOutline;
@class TDPoint;
@class TDVectorPathCommand;
@class TDEmojiCategory;
@class TDEmojiKeywords;
@class TDSticker;
@class TDThumbnail;
@class TDNewSticker;
@class TDInputFile;
@class TDStickerType;

NS_ASSUME_NONNULL_BEGIN

TDInputFile *TGInputFileWithId(long long fileId);
TDStickerType *TGStickerTypeRegular(void);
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
int64_t TGStickerPreviewFileId(TDSticker *sticker);
NSString *TGStickerPreviewUniqueId(TDSticker *sticker);
NSArray<TDSticker *> *TGStickersInCustomEmojiIdOrder(NSArray<TDSticker *> *stickers, NSArray<NSNumber *> *customEmojiIds);

NSArray<NSArray<TDVectorPathCommand *> *> *TGStickerOutlinePaths(TDOutline *outline);
TDPoint *_Nullable TGStickerOutlineEndPoint(TDVectorPathCommand *command);
NSArray<NSString *> *TGStickerEmojiCategoryEmojis(TDEmojiCategory *category);
NSArray *TGStickerEmojiSuggestionEntries(TDEmojiKeywords *keywords);

NS_ASSUME_NONNULL_END

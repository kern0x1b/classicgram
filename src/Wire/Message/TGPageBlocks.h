#import <Foundation/Foundation.h>

@class TDPageBlock;
@class TDPhoto;
@class TDPhotoSize;
@class TDRichText;
@class TDTextEntity;

NS_ASSUME_NONNULL_BEGIN

extern NSString *const TGPageAnchorLinkScheme;

NSString *TGPageRichText(TDRichText *_Nullable node, NSArray<TDTextEntity *> *_Nullable *_Nullable entities);
TDRichText *_Nullable TGPageBlockText(TDPageBlock *_Nullable block);
NSString *TGPageBlockPlainText(TDPageBlock *_Nullable block);
TDPageBlock *_Nullable TGPageBlockMedia(TDPageBlock *_Nullable block);
TDRichText *_Nullable TGPageMediaCaptionText(TDPageBlock *_Nullable block);
NSString *_Nullable TGPageBlockURL(TDPageBlock *_Nullable block);
NSNumber *_Nullable TGPageMediaFileId(TDPageBlock *_Nullable block);
void TGPageMediaSize(TDPageBlock *_Nullable block, NSInteger *width, NSInteger *height);
TDPhotoSize *_Nullable TGPageBiggestPhotoSize(TDPhoto *_Nullable photo);

NS_ASSUME_NONNULL_END

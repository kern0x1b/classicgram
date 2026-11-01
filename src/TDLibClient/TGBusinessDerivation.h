#import <Foundation/Foundation.h>

@class TDBusinessLocation;
@class TDInputBusinessStartPage;
@class TDInputFile;
@class TDSticker;

NS_ASSUME_NONNULL_BEGIN

TDInputFile *_Nullable TGBusinessStartPageStickerInput(TDSticker *_Nullable sticker);
TDInputBusinessStartPage *_Nullable TGBusinessStartPageInput(NSString *title, NSString *message, TDSticker *_Nullable sticker);
TDBusinessLocation *_Nullable TGBusinessLocationInput(NSString *_Nullable address, double latitude, double longitude, BOOL hasPoint);
void TGBusinessLocationContentFromLocation(TDBusinessLocation *_Nullable location, NSString *_Nullable *_Nonnull addressText, BOOL *_Nonnull hasPoint, double *_Nonnull latitude, double *_Nonnull longitude);

NS_ASSUME_NONNULL_END

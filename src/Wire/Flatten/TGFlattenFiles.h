#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

NSData * _Nullable TGFilesDataFromBase64(id _Nullable value);
@class TDPhotoSize;
TDPhotoSize *_Nullable TGBestPhotoSizeForWidthScale(NSArray<TDPhotoSize *> *_Nullable sizes, CGFloat width, CGFloat scale);
@class TDFile;
@class TDThumbnail;
TDFile *_Nullable TGDecodableThumbnailFile(TDThumbnail *_Nullable thumbnail);

NS_ASSUME_NONNULL_END

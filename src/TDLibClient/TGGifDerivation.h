#import <Foundation/Foundation.h>

@class TDAnimation;
@class TDFile;

NS_ASSUME_NONNULL_BEGIN

TDFile *_Nullable TGGifPreviewFile(TDAnimation *animation);
BOOL TGGifPreviewIsVideo(TDAnimation *animation);
NSString *TGGifPreviewUniqueId(TDAnimation *animation);

NS_ASSUME_NONNULL_END

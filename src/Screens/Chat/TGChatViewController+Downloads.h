#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Downloads)
- (void)applyPictureTo:(UIImageView *)imageView message:(TGMessagePresentation *)m atSize:(CGSize)size;
- (void)fileStateChanged:(TGFileStateDidChangePayload *)payload;
- (void)storeImage:(UIImage *)image forFile:(NSNumber *)fileId;
- (void)beginDownloadHUDForFile:(long long)fileId;
- (void)endDownloadHUDForFile:(long long)fileId;
- (void)fetchVisiblePictures;
- (CGFloat)pictureDecodeLimit;
- (void)refreshFileStatusForFile:(NSNumber *)fileId;
- (void)applyPictureTo:(UIImageView *)view message:(TGMessagePresentation *)m;
- (BOOL)mediaSpoilerActiveForMessage:(TGMessagePresentation *)m;
- (NSNumber *)pictureFileIdFor:(TGMessagePresentation *)m;
- (UIImage *)imageFor:(TGMessagePresentation *)m;
- (BOOL)pictureFailedFor:(TGMessagePresentation *)m;
- (UIImage *)retryGlyphOfSide:(CGFloat)side;
- (CGSize)declaredPixelSizeFor:(TGMessagePresentation *)m;
- (CGSize)imageSizeFor:(TGMessagePresentation *)m;
- (CGFloat)decodeLimitFor:(TGMessagePresentation *)m;
- (BOOL)messageIsSticker:(TGMessagePresentation *)m;
- (BOOL)animatedEmojiWithoutSticker:(TGMessagePresentation *)m;
- (UIImage *)minithumbnailImageFor:(TGMessagePresentation *)m;
- (void)warmMinithumbnailsFor:(NSArray *)messages;

@end

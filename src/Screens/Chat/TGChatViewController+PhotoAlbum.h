#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (PhotoAlbum)
- (void)pickPhotoAlbum;
- (void)sendPickedPhotos:(NSArray *)paths spoiler:(BOOL)spoiler;
- (void)sendAlbumBatch:(NSArray *)paths caption:(NSString *)caption spoiler:(BOOL)spoiler selfDestructSeconds:(NSInteger)selfDestructSeconds replyTo:(int64_t)replyToId options:(NSDictionary *)options;

@end

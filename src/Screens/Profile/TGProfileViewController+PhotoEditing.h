#import <UIKit/UIKit.h>

#import "TGProfileViewController.h"

@interface TGProfileViewController (PhotoEditing)

- (void)pickChatPhoto;

- (void)pickPersonalPhotoSuggesting:(BOOL)suggest;

- (void)removeChatPhoto;

- (void)removePersonalPhoto;

- (NSString *)writeJpegOf:(UIImage *)image maxSide:(CGFloat)maxSide named:(NSString *)name;

- (void)handlePickedProfilePhotoInfo:(NSDictionary *)info mode:(NSInteger)mode;

- (void)applyPickedPersonalPhoto:(UIImage *)image suggest:(BOOL)suggest;

- (void)applyPickedStoryPhoto:(UIImage *)image;

- (void)applyPickedChatPhoto:(UIImage *)image;

@end

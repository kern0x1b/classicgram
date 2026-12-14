#import <UIKit/UIKit.h>

@interface TGProfileViewController (PhotoEditing)

- (void)pickChatPhoto;

- (void)pickPersonalPhotoSuggesting:(BOOL)suggest;

- (void)removeChatPhoto;

- (void)removePersonalPhoto;

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker;

- (NSString *)writeJpegOf:(UIImage *)image maxSide:(CGFloat)maxSide named:(NSString *)name;

- (void)imagePickerController:(UIImagePickerController *)picker
	didFinishPickingMediaWithInfo:(NSDictionary *)info;

- (void)applyPickedPersonalPhoto:(UIImage *)image suggest:(BOOL)suggest;

- (void)applyPickedStoryPhoto:(UIImage *)image;

- (void)applyPickedChatPhoto:(UIImage *)image;

@end

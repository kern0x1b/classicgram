#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Camera)
- (void)takePhoto;
- (void)stageImageForSending:(UIImage *)image completion:(void (^)(NSString *path))completion;
- (void)pastePhoto;
- (void (^)(TDMessage *_Nullable message, TDError *_Nullable error))mediaSendFailureCompletionWithText:(NSString *)text;
- (void)imagePickerController:(UIImagePickerController *)picker
	didFinishPickingMediaWithInfo:(NSDictionary *)info;
- (void)presentSendPreviewForImage:(UIImage *)image
						  videoPath:(NSString *)videoPath
					  videoDuration:(NSTimeInterval)videoDuration
						  videoSize:(CGSize)videoSize;
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker;

@end

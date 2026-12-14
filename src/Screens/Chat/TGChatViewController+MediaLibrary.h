#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (MediaLibrary)
- (void)pickMusic;
- (void)mediaPicker:(MPMediaPickerController *)mediaPicker
	didPickMediaItems:(MPMediaItemCollection *)collection;
- (void)mediaPickerDidCancel:(MPMediaPickerController *)mediaPicker;
- (void)pickMedia;
- (void)handleAttachPickOfMovie:(NSString *)moviePath image:(UIImage *)image assetURL:(NSURL *)assetURL;

@end

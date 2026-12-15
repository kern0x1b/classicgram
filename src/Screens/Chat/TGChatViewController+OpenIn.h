#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (OpenIn)
- (BOOL)offerOpenInForFileAtPath:(NSString *)path fromRow:(NSInteger)row;
- (void)documentInteractionControllerDidDismissOpenInMenu:
	(UIDocumentInteractionController *)controller;

@end

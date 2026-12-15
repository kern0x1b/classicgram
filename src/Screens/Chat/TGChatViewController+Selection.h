#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Selection) <TGChatLayoutBridgeSelectionDelegate>
- (void)runSelectionMore:(NSString *)chosen;
- (void)deleteSelectedForEveryone:(BOOL)forEveryone;
- (void)endSelection;
- (void)toggleSelectionOfRow:(NSInteger)row;
- (UIImage *)selectionGlyphChecked:(BOOL)checked;
- (void)beginSelectionWithMessage:(int64_t)messageId;
- (void)openInfoForMessageId:(int64_t)messageId;
- (void)openInfoForMessageId:(int64_t)messageId section:(NSString *)section;
- (BOOL)saveMediaMessageToCameraRoll:(TGMessagePresentation *)m;
- (void)autosaveMessageIfNeeded:(TGMessagePresentation *)m;
- (void)fetchMissingSelectionPermissions;

@end

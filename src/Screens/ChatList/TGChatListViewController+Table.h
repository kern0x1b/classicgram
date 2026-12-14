#import "TGChatListViewControllerInternal.h"

@interface TGChatListViewController (Table)
- (void)rowHeld:(UILongPressGestureRecognizer *)hold;
- (void)showActionsForChatAtIndexPath:(NSIndexPath *)path;
- (void)presentActionsForChatAtIndexPath:(NSIndexPath *)path chat:(int64_t)expected markedUnread:(BOOL)markedUnread;
- (NSArray *)rowActionItemsForChat:(int64_t)chatId
							pinned:(BOOL)pinned
							 muted:(BOOL)muted
							unread:(BOOL)unread
						hasFolders:(BOOL)hasFolders
							 group:(BOOL)isGroup;
- (NSArray *)rowActionKindsWithFolders:(BOOL)hasFolders;
- (void)runChatAction:(NSInteger)choice;
- (void)showFoldersForChat:(int64_t)chatId;
- (void)showAllFoldersForChat:(int64_t)chatId;
- (void)toggleChat:(int64_t)chatId inFolder:(NSInteger)folderId;
- (NSArray *)notificationMenuKindsForChatMuted:(BOOL)muted usesDefault:(BOOL)usesDefault;
- (NSArray *)notificationMenuItemsForChat:(int64_t)chatId
									muted:(BOOL)muted
								  preview:(BOOL)preview
							  usesDefault:(BOOL)usesDefault;
- (void)togglePreviewForChat:(int64_t)chatId currentlyOn:(BOOL)preview;
- (void)applyNotificationMenuKind:(NSString *)kind
						  forChat:(int64_t)chatId
						previewOn:(BOOL)preview;
- (void)showNotificationOptionsForChat:(int64_t)chatId;
- (void)askCustomMuteForChat:(int64_t)chatId;
- (void)dismissMutePicker;
- (void)commitMutePicker;
- (void)alertView:(UIAlertView *)alertView didDismissWithButtonIndex:(NSInteger)buttonIndex;
- (NSString *)unmuteTitleForChat:(int64_t)chatId;
- (NSInteger)pinnedChatCount;
- (void)showChatPinLimitReachedAlert:(NSInteger)max;
- (void)pinChat:(int64_t)chatId pinned:(BOOL)pinned;
- (void)beginDeletingChat:(int64_t)chatId revoke:(BOOL)revoke;

@end

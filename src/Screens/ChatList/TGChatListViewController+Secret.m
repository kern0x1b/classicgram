#import "TDLib.h"
#import "TGNotificationCatalog.h"
#import "TGUnreadSummaryKey.h"
#import "TDError.h"
#import "TGStringTruncation.h"
#import "TGDateUtils.h"
#import "TGChatDateKind.h"
#import "TGClient+ChatManagement.h"
#import "TGChatListViewControllerInternal.h"
#import "TGAvatarArrivalCoalescer.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGActionSheet.h"
#import "TGChatFolderLinkPreviewViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "RootViewController.h"
#import "TGChatViewController.h"
#import "TGClient+ChatList.h"
#import "TGClient+Notifications.h"
#import "TGFlattenChatList.h"
#import "TGClient+Stories.h"
#import "TGStoryService.h"
#import "TGChatService.h"
#import "TGFriendlyError.h"
#import "TGClient+Files.h"
#import "TGClient+SecretChats.h"
#import "TGFileDownloadService.h"
#import "TGSettingsService.h"
#import "TGChatDerivation.h"
#import "TGFolderListViewController.h"
#import "TGStoryComposer.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGContactsViewController.h"
#import "TGPopupMenu.h"
#import "TGSnackbar.h"
#import "TGSearchViewController.h"
#import "TGSwipeGestureRecognizer.h"
#import "TGEmoji.h"
#import "TGActionsMenu.h"
#import "TGSavedMessagesViewController.h"
#import "TGPreferenceFlags.h"
#import "TGPreferences.h"
#import "UIView+SafeTint.h"
#import "TGDiskCache.h"
#import "TGImageDecode.h"
#import "AppDelegate.h"
#import <QuartzCore/QuartzCore.h>

#import "TGAlertView.h"
#import "TGChatListHelpers.h"
#import "TGChatCell.h"
#import "TGStoriesViewController.h"
#import "TGImageRender.h"
#import "TGContactsService.h"
UIColor *TGSecretChatColour(void) {
	static UIColor *colour = nil;
	if (!colour)
		colour = [UIColor colorWithRed:0x22 / 255.0f green:0x9a / 255.0f
								  blue:0x0a / 255.0f
								 alpha:1.0f];
	return colour;
}


@implementation TGChatListViewController (Secret)

- (NSString *)secretHandshakeTextForChat:(TDChat *)chat {
	if (self.searchResults)
		return nil;
	int64_t chatId = chat.identifier;
	if (!chatId || [TGContactsService secretChatIdForChat:chatId] == 0)
		return nil;

	NSNumber *key = @(chatId);
	NSString *cached = self.secretStatuses[key];
	if (cached)
		return cached.length ? cached : nil;
	if ([self.secretStatusesRequested containsObject:key])
		return nil;
	[self.secretStatusesRequested addObject:key];

	__weak typeof(self) weakSelf = self;
	[TGChatService secretChatStatusForChat:chatId completion:^(NSString *status, TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSString *line = TGReplyString(status);
		if (error != nil || !line) {
			[strongSelf.secretStatusesFailed addObject:key];
			return;
		}
		strongSelf.secretStatuses[key] = line;
		if (line.length)
			[strongSelf refreshScreen];
	}];
	return nil;
}

- (void)secretChatStateNotificationReceived:(TGSecretChatStateDidChangePayload *)payload {
	int64_t secretId = payload.secretChatId;

	NSMutableSet *keys = [NSMutableSet setWithSet:self.secretStatusesRequested];
	[keys addObjectsFromArray:self.secretStatuses.allKeys];

	NSNumber *affectedKey = nil;
	for (NSNumber *key in keys) {
		if ([TGContactsService secretChatIdForChat:key.longLongValue] == secretId) {
			affectedKey = key;
			break;
		}
	}
	if (!affectedKey)
		return;

	[self.secretStatusesRequested removeObject:affectedKey];
	[self.secretStatusesFailed removeObject:affectedKey];
	[self.secretStatuses removeObjectForKey:affectedKey];
	[self refreshScreen];
}

@end

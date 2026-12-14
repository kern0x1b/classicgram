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
static BOOL TGChatDateUses12Hour(void) {
	static BOOL twelve = NO;
	static BOOL asked = NO;
	if (!asked) {
		asked = YES;
		NSString *shape = [NSDateFormatter dateFormatFromTemplate:@"j" options:0 locale:[NSLocale currentLocale]];
		twelve = ([shape rangeOfString:@"a"].location != NSNotFound);
	}
	return twelve;
}

NSString *TGChatDateParts(NSTimeInterval unix, NSString **suffix, BOOL *bold) {
	if (suffix)
		*suffix = nil;
	if (bold)
		*bold = NO;
	if (unix <= 0)
		return @"";

	time_t then = (time_t)unix;
	time_t now = (time_t)[[NSDate date] timeIntervalSince1970];
	struct tm thenParts, nowParts;
	localtime_r(&then, &thenParts);
	localtime_r(&now, &nowParts);

	TGChatDateKind kind = TGChatDateKindForAge(thenParts.tm_year == nowParts.tm_year,
		nowParts.tm_yday - thenParts.tm_yday);
	if (kind == TGChatDateKindTime) {
		if (!TGChatDateUses12Hour())
			return [TGDateUtils stringForShortTime:(int)unix];
		if (bold)
			*bold = YES;
		if (suffix)
			*suffix = [@" " stringByAppendingString:
					[TGDateUtils stringForClockMarker:(int)unix]];
		return [TGDateUtils stringForShortTimeWithoutMarker:(int)unix];
	}
	if (kind == TGChatDateKindWeekday)
		return [TGDateUtils shortWeekdayNameForTmWday:thenParts.tm_wday];
	return [TGDateUtils stringForShortDate:(int)unix];
}


#import "TDLib.h"
#import "TGNotificationCatalog.h"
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
#import "TGSearchViewController.h"
#import "TGSwipeGestureRecognizer.h"
#import "TGEmoji.h"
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
@implementation TGChatListViewController (Stories)

- (UIView *)storyTrayWithWidth:(CGFloat)width top:(CGFloat)top {
	NSMutableArray *photos = [NSMutableArray arrayWithCapacity:self.storyPosters.count];
	for (NSDictionary *poster in self.storyPosters) {
		NSString *posterKey = TGAvatarKeyForPoster(poster);
		UIImage *photo = posterKey.length ? self.avatarCache.images[posterKey] : nil;
		[photos addObject:photo ?: [NSNull null]];
	}
	TGChatListStoryTray *tray = [[TGChatListStoryTray alloc] initWithWidth:width
																	   top:top
																   posters:self.storyPosters
																	photos:photos];
	tray.delegate = self;
	return tray;
}

- (void)storyTray:(TGChatListStoryTray *)tray didSelectPosterAtIndex:(NSInteger)index {
	if (index < 0 || index >= (NSInteger)self.storyPosters.count)
		return;

	NSDictionary *poster = self.storyPosters[index];
	int64_t chatId = [poster[@"chatId"] longLongValue];
	if (!chatId)
		return;
	[TGStoriesViewController openStoriesForChat:chatId
										   name:TGReplyString(poster[@"title"])
										   from:self];
}

- (void)loadActiveStoriesForPosters {
	__weak typeof(self) weakSelf = self;
	[TGStoryService loadActiveStoriesArchived:NO completion:^(TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf || error == nil)
			return;
		strongSelf.lastStorySweep = 0;
	}];
}

- (void)refreshStoryPosters {
	if (self.showsArchive) {
		if (self.storyPosters.count) {
			self.storyPosters = nil;
			[self rebuildTableHeader];
		}
		return;
	}

	NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
	if (now - self.lastStorySweep < 20.0 &&
		(self.storyPosters || self.storyProbesPending > 0))
		return;
	self.lastStorySweep = now;

	NSArray *candidates = self.chats;
	if (candidates.count > 40)
		candidates = [candidates subarrayWithRange:NSMakeRange(0, 40)];

	NSMutableSet *probed = [NSMutableSet set];
	for (TDChat *chat in candidates)
		[probed addObject:@(chat.identifier)];
	NSMutableDictionary *kept = [NSMutableDictionary dictionary];
	for (NSNumber *known in self.storyPostersById) {
		if (![probed containsObject:known])
			kept[known] = self.storyPostersById[known];
	}

	self.storyPostersById = kept;
	self.storyProbesPending = 0;
	if (!candidates.count) {
		[self commitStoryPosters];
		return;
	}

	[self loadActiveStoriesForPosters];
	[self commitStoryPosters];
}

- (void)commitStoryPosters {
	NSArray *sorted = [self.storyPostersById.allValues sortedArrayUsingComparator:
			^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
				BOOL unreadA = [a[@"unread"] boolValue];
				BOOL unreadB = [b[@"unread"] boolValue];
				if (unreadA != unreadB)
					return unreadA ? NSOrderedAscending : NSOrderedDescending;
				long long orderA = [a[@"order"] longLongValue];
				long long orderB = [b[@"order"] longLongValue];
				if (orderA == orderB)
					return NSOrderedSame;
				return orderA > orderB ? NSOrderedAscending : NSOrderedDescending;
			}];

	BOOL had = self.storyPosters.count > 0;
	self.storyPosters = sorted;
	if (had || sorted.count)
		[self rebuildTableHeader];
}

- (void)addStory {
	__weak typeof(self) weakSelf = self;
	[TGStoryComposer presentFrom:self anchor:[self.view convertRect:self.sheetAnchorRect toView:nil] completion:^(BOOL posted) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf || !posted)
			return;
		strongSelf.lastStorySweep = 0;
		[TGStoryService loadActiveStoriesArchived:NO completion:^(TDError *error) {
			TGChatListViewController *innerSelf = weakSelf;
			if (!innerSelf || error == nil)
				return;
			innerSelf.lastStorySweep = 0;
			[[[TGAlertView alloc] initWithTitle:TGStr_Error_ChatList_LoadStories() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
		}];
		[strongSelf refreshStoryPosters];
	}];
}

- (BOOL)storyPostersUseAvatarKey:(NSString *)avatarKey {
	for (NSDictionary *poster in (self.storyPosters))
		if ([avatarKey isEqualToString:(TGAvatarKeyForPoster(poster))])
			return YES;
	return NO;
}

@end

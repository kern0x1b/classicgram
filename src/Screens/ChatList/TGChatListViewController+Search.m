#import "TGClient+ChatStore.h"
#import "TGOpenTiming.h"
#import "TGChatPreviewKind.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGStringTruncation.h"
#import "TGChatSwipeActions.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+ChatState.h"
#import "TGChatTitleCredibility.h"
#import "TGChatListViewControllerInternal.h"
#import "TGChatListRowData.h"
#import "TGChatDerivation.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGChatViewController.h"
#import "TGPreferenceFlags.h"
#import "TGPreferences.h"
#import "TGTopicsViewController.h"
#import "TGDirectMessagesViewController.h"
#import "TGClient+ChatList.h"
#import "TGChatService.h"
#import "TGClient+Notifications.h"
#import "TGClient+SecretChats.h"
#import "TGFileDownloadService.h"
#import "TGTheme.h"
#import "TGSingleLinePreview.h"
#import "TGIcons.h"
#import "TGPopupMenu.h"
#import "TGSnackbar.h"
#import "TGSwipeGestureRecognizer.h"
#import "TGEmoji.h"
#import "TGDiskCache.h"
#import "TGImageDecode.h"
#import "TGLaunchTiming.h"
#import "TGChatListHelpers.h"
#import "TGChatCell.h"
#import "TGAccountManager.h"
#import "TGTableSection.h"
#import "TGTableRow.h"
#import "TGSettingsService.h"
#import "TGMessageService.h"

@implementation TGChatListViewController (Search)

#pragma mark - search

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
	[searchBar resignFirstResponder];
}

- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar {
	searchBar.text = @"";
	self.searchResults = nil;
	[searchBar resignFirstResponder];
	[self refreshScreen];
	self.searchBarRevealed = NO;
	[self snapSearchBar:self.tableView];
}

- (NSArray *)visibleChats {
	if (self.searchResults)
		return self.searchResults;

	BOOL hideSaved = [[self headerRows] containsObject:@"saved"];
	int64_t saved = hideSaved ? [TGSettingsService savedMessagesChatId] : 0;
	if (!hideSaved && !self.chatsPendingDeletion.count)
		return self.chats;

	NSMutableArray *rest = [NSMutableArray array];
	for (TDChat *c in self.chats) {
		int64_t chatId = c.identifier;

		if (chatId == saved || [self.chatsPendingDeletion containsObject:@(chatId)])
			continue;
		[rest addObject:c];
	}
	return rest;
}

- (TDChat *)chatAtIndexPath:(NSIndexPath *)path {
	NSArray *sections = self.screen.sections;
	if (path.section >= (NSInteger)sections.count)
		return nil;
	TGTableSection *section = sections[path.section];
	if (path.row >= (NSInteger)section.rows.count)
		return nil;
	TGTableRow *row = section.rows[path.row];
	id<TGTableSlotData> slot = row.componentData;
	if (![slot isKindOfClass:[TGChatListRowData class]])
		return nil;
	return ((TGChatListRowData *)slot).chat;
}

- (NSArray *)chatsWithinRows:(NSInteger)margin {
	NSArray *chats = [self visibleChats];
	NSInteger first = NSIntegerMax;
	NSInteger last = -1;
	for (NSIndexPath *path in ([self.tableView indexPathsForVisibleRows])) {
		TDChat *held = [self chatAtIndexPath:path];
		if (!held)
			continue;
		for (NSInteger index = 0; index < (NSInteger)chats.count; index++) {
			TDChat *chat = chats[index];
			if (chat.identifier != held.identifier)
				continue;
			first = MIN(first, index);
			last = MAX(last, index);
			break;
		}
	}
	if (last < 0) {
		first = 0;
		last = margin;
	} else {
		first -= margin;
		last += margin;
	}
	NSMutableArray *window = [NSMutableArray array];
	for (NSInteger index = MAX(first, 0); index <= MIN(last, (NSInteger)chats.count - 1); index++)
		[window addObject:chats[index]];
	return window;
}

- (NSString *)swipeActionTitleForKind:(NSString *)kind chat:(TDChat *)chat {
	if ([kind isEqualToString:@"unmute"])
		return TGStr_ChatList_Context_Unmute();
	if ([kind isEqualToString:@"mute"])
		return TGStr_ChatList_Context_Mute();
	if ([kind isEqualToString:@"unarchive"])
		return TGStr_ChatList_Context_Unarchive();
	if ([kind isEqualToString:@"archive"])
		return TGStr_ChatList_Context_Archive();
	return TGChatIsGroup(chat)
		? TGStr_PeerInfo_AlertLeaveAction()
		: TGStr_Common_Delete();
}

- (NSArray *)swipeKindsForChat:(TDChat *)chat {
	BOOL muted = [TGChatService effectiveMutedForChat:chat];
	return TGChatSwipeActionKinds(chat, muted, self.searchResults != nil,
		self.multiSelecting, self.showsArchive);
}

- (NSArray *)swipeActionsForKinds:(NSArray *)kinds chat:(TDChat *)chat {
	if (!kinds.count || !chat)
		return nil;

	NSMutableArray *actions = [NSMutableArray arrayWithCapacity:kinds.count];
	for (NSString *kind in kinds) {
		NSMutableDictionary *action = [NSMutableDictionary dictionaryWithDictionary:@{
			@"kind" : kind,
			@"title" : [self swipeActionTitleForKind:kind chat:chat],
		}];
		if ([kind isEqualToString:@"delete"])
			action[@"destructive"] = @YES;
		[actions addObject:action];
	}
	return actions;
}

- (void)closeOpenSwipeCellAnimated:(BOOL)animated {
	TGChatCell *open = self.openSwipeCell;
	self.openSwipeCell = nil;
	[open setSwipeActionsVisible:NO animated:animated];
}

- (void)runSwipeAction:(NSString *)kind forCell:(TGChatCell *)cell {
	if (!cell)
		return;
	NSIndexPath *path = [self.tableView indexPathForCell:cell];
	if (!path)
		return;
	TDChat *chat = [self chatShownByCell:cell];
	if (!chat)
		return;

	int64_t chatId = chat.identifier;
	if (!chatId)
		return;

	[cell setSwipeActionsVisible:NO animated:YES];
	if (self.openSwipeCell == cell)
		self.openSwipeCell = nil;

	if ([kind isEqualToString:@"unmute"]) {
		__weak typeof(self) weakSelf = self;
		[TGChatService setChat:chatId
					muteForSeconds:0
						completion:^(TDError *error) {
							TGChatListViewController *strongSelf = weakSelf;
							if (!strongSelf)
								return;
							if (error) {
								[strongSelf showNotificationsAlertWithMessage:TGStr_ChatList_SettingCouldNotBeChangedMessage()];
								return;
							}
							[strongSelf reload];
						}];
	} else if ([kind isEqualToString:@"mute"]) {
		self.actionChat = chat;
		CGRect rect = [self.tableView rectForRowAtIndexPath:path];
		self.menuPoint = [self.tableView convertPoint:
				CGPointMake(120, CGRectGetMaxY(rect) - 10)
											   toView:self.navigationController.view];
		self.menuRowRect = [self.tableView convertRect:rect toView:self.navigationController.view];
		[self showMuteDurationsForChat:chatId];
	} else if ([kind isEqualToString:@"archive"]) {
		[self setChat:chatId archived:YES];
	} else if ([kind isEqualToString:@"unarchive"]) {
		[self setChat:chatId archived:NO];
	} else if ([kind isEqualToString:@"delete"]) {
		[self confirmDeleteChat:chat];
	}
}

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell
	forRowAtIndexPath:(NSIndexPath *)indexPath {
	[super tableView:tableView willDisplayCell:cell forRowAtIndexPath:indexPath];
	TDChat *c = [self chatAtIndexPath:indexPath];
	if (!c)
		return;
	NSString *avatarKey = TGAvatarKeyForChat(c);
	if (avatarKey.length && !self.avatarCache.images[avatarKey] &&
		![self.avatarCache.requested containsObject:avatarKey])
		[self startAvatarLoadForKey:avatarKey];
}

- (void)tableView:(UITableView *)tableView didEndDisplayingCell:(UITableViewCell *)cell
	   forRowAtIndexPath:(NSIndexPath *)indexPath {
	if (!self.avatarCache.inFlight.count)
		return;
	NSSet *wanted = [self avatarKeysWanted];
	for (NSString *avatarKey in [self.avatarCache.inFlight allObjects]) {
		if ([wanted containsObject:avatarKey])
			continue;
		[self.avatarCache.inFlight removeObject:avatarKey];
		[self.avatarCache.requested removeObject:avatarKey];
		NSNumber *fileId = [self avatarFileIdForKey:avatarKey];
		if ([fileId isKindOfClass:[NSNumber class]])
			[TGFileDownloadService cancelDownloadOfFile:[fileId longLongValue] onlyIfPending:NO];
	}
}

- (void)headerRowTapped:(NSString *)kind {
	if (self.multiSelecting)
		return;
	if (self.openSwipeCell) {
		[self closeOpenSwipeCellAnimated:YES];
		return;
	}
	if ([kind isEqualToString:@"archive"])
		[self openArchive];
	else
		[self openSavedMessages];
}

- (void)chatRowTapped:(TDChat *)c {
	TGBeginOpenTimingFromTap();
	if (self.multiSelecting) {
		[self toggleMultiSelectForChat:c];
		return;
	}

	if (self.openSwipeCell) {
		[self closeOpenSwipeCellAnimated:YES];
		return;
	}

	int64_t chatId = c.identifier;
	if (!chatId)
		return;
	if (chatId == [TGSettingsService savedMessagesChatId] && [TGPreferences savedMessagesShowsTopics]) {
		[self openSavedMessages];
		return;
	}
	if ([TGChatService isForumChat:c]) {
		TGTopicsViewController *topics = [[TGTopicsViewController alloc] init];
		topics.chatId = chatId;
		topics.chatTitle = TGChatTitle(c, [TGSettingsService savedMessagesChatId]);
		[self presentChatController:topics];
		return;
	}

	if ([TGChatService isAdministeredDirectMessagesChat:c]) {
		TGDirectMessagesViewController *topics =
			[[TGDirectMessagesViewController alloc] init];
		topics.chatId = chatId;
		topics.chatTitle = TGChatTitle(c, [TGSettingsService savedMessagesChatId]);
		[self presentChatController:topics];
		return;
	}

	[self prefetchOpenHistoryForChat:chatId];

	TGChatViewController *vc = [[TGChatViewController alloc] init];
	vc.chatId = chatId;
	vc.chatTitle = TGChatTitle(c, [TGSettingsService savedMessagesChatId]);
	vc.group = TGChatIsGroup(c);
	[self presentChatController:vc];
}

- (void)reorderPinnedChatFrom:(NSInteger)from to:(NSInteger)to {
	NSInteger pinned = 0;
	while (pinned < (NSInteger)self.chats.count && TGChatIsPinnedInMain(self.chats[pinned]))
		pinned++;
	if (from < 0 || to < 0 || from >= pinned || to >= pinned || from == to)
		return;

	NSArray *previousChats = self.chats;
	NSMutableArray *reordered = [self.chats mutableCopy];
	id moved = reordered[from];
	[reordered removeObjectAtIndex:from];
	[reordered insertObject:moved atIndex:to];
	self.chats = reordered;

	NSMutableArray *ids = [NSMutableArray array];
	for (NSInteger i = 0; i < pinned; i++) {
		NSNumber *key = @(((TDChat *)reordered[i]).identifier);
		if ([key isKindOfClass:[NSNumber class]])
			[ids addObject:key];
	}
	if (!ids.count)
		return;

	__weak typeof(self) weakSelf = self;
	[TGChatService setPinnedChats:ids inList:[self currentListId] completion:^(TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			strongSelf.chats = previousChats;
			[strongSelf refreshScreen];
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGStr_ChatList_Context_PinFailed()
						   seconds:2
						  onCommit:nil];
		}
	}];
}

static const NSInteger kTGOpenHistoryPageLimit = 60;
static const NSInteger kTGOpenUnreadContextRows = 12;
static const NSInteger kTGOpenRestoreContextRows = 25;
static const NSInteger kTGOpenUnreadSlack = 4;
extern NSString *const TGChatScrollPositionsKey;

- (void)prefetchOpenHistoryForChat:(int64_t)chatId {
	if (!chatId)
		return;

	NSInteger unreadOnOpen = [TGChatService unreadCountInChat:chatId];
	long long lastReadInbox = [TGMessageService lastReadIncomingMessageInChat:chatId];

	int64_t anchorMessageId = 0;
	NSInteger newerWanted = 0;

	if (unreadOnOpen > 0 && lastReadInbox != 0) {
		NSInteger newer = unreadOnOpen + kTGOpenUnreadSlack;
		if (newer > kTGOpenHistoryPageLimit - kTGOpenUnreadContextRows)
			newer = kTGOpenHistoryPageLimit - kTGOpenUnreadContextRows;
		anchorMessageId = lastReadInbox;
		newerWanted = newer;
	} else {
		NSDictionary *known = [[NSUserDefaults standardUserDefaults]
			dictionaryForKey:[TGAccountManager defaultsKey:TGChatScrollPositionsKey]];
		NSDictionary *stored = known[[NSString stringWithFormat:@"%lld", chatId]];
		int64_t remembered = [stored[@"m"] longLongValue];
		if (remembered != 0) {
			anchorMessageId = remembered;
			newerWanted = kTGOpenRestoreContextRows;
		}
	}

	[TGMessageService prefetchLocalHistoryForChat:chatId aroundMessage:anchorMessageId
								  newer:newerWanted
								  limit:kTGOpenHistoryPageLimit];
}

- (BOOL)searchBarShouldBeginEditing:(UISearchBar *)searchBar {
	TGSearchViewController *search = [[TGSearchViewController alloc] init];
	search.archiveOnly = self.showsArchive;
	[self.navigationController pushViewController:search animated:YES];
	return NO;
}

- (void)styleSearchBar {
	TGTheme *theme = [TGTheme shared];
	self.searchBar.barStyle = UIBarStyleDefault;
	if ([self.searchBar respondsToSelector:@selector(setBackgroundImage:)]) {
		[self.searchBar setBackgroundImage:[UIImage imageNamed:@"SearchBarBackground.png"]];
	}
	if ([self.searchBar respondsToSelector:@selector(setBarTintColor:)]) {
		self.searchBar.barTintColor = [theme listBackgroundColour];
		[self.searchBar tg_setTintColor:[theme accentColour]];
	} else {
		[self.searchBar tg_setTintColor:[UIColor colorWithWhite:0.68f alpha:1.0f]];
	}
}

@end

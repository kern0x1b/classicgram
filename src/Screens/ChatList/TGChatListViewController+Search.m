#import "TGChatPreviewKind.h"
#import "TDError.h"
#import "TGStringTruncation.h"
#import "TGChatSwipeActions.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+ChatState.h"
#import "TGChatTitleCredibility.h"
#import "TGChatListViewControllerInternal.h"
#import "TGChatListRowData.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGChatViewController.h"
#import "TGPreferenceFlags.h"
#import "TGTopicsViewController.h"
#import "TGDirectMessagesViewController.h"
#import "TGClient+ChatList.h"
#import "TGClient+Notifications.h"
#import "TGClient+Files.h"
#import "TGClient+SecretChats.h"
#import "TGTheme.h"
#import "TGSingleLinePreview.h"
#import "TGIcons.h"
#import "TGPopupMenu.h"
#import "TGSnackbar.h"
#import "TGSwipeGestureRecognizer.h"
#import "TGEmoji.h"
#import "TGActionsMenu.h"
#import "TGDiskCache.h"
#import "TGImageDecode.h"
#import "AppDelegate.h"
#import "TGChatListHelpers.h"
#import "TGChatCell.h"
#import "TGAccountManager.h"
#import "TGTableSection.h"
#import "TGTableRow.h"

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
	int64_t saved = hideSaved ? [[TGClient shared] savedMessagesChatId] : 0;
	if (!hideSaved && !self.chatsPendingDeletion.count)
		return self.chats;

	NSMutableArray *rest = [NSMutableArray array];
	for (NSDictionary *c in self.chats) {
		int64_t chatId = [c[@"id"] longLongValue];

		if (chatId == saved || [self.chatsPendingDeletion containsObject:@(chatId)])
			continue;
		[rest addObject:c];
	}
	return rest;
}

- (NSDictionary *)chatAtIndexPath:(NSIndexPath *)path {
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
	for (NSIndexPath *path in ([self.tableView indexPathsForVisibleRows] ?: @[])) {
		NSDictionary *held = [self chatAtIndexPath:path];
		if (!held)
			continue;
		for (NSInteger index = 0; index < (NSInteger)chats.count; index++) {
			NSDictionary *chat = chats[index];
			if ([chat[@"id"] longLongValue] != [held[@"id"] longLongValue])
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

- (void)fetchRowDetailForChat:(NSDictionary *)chat {
	if (self.searchResults)
		return;
	NSNumber *key = chat[@"id"];
	if (![key isKindOfClass:[NSNumber class]] || ![key longLongValue])
		return;
	if (self.rowDetails[key] || [self.rowDetailsRequested containsObject:key])
		return;
	if (self.rowDetails.count >= kRowDetailCacheLimit)
		[self pruneRowDetails];
	[self.rowDetailsRequested addObject:key];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] rowDetailForChat:[key longLongValue] completion:^(NSDictionary *reply, TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		NSDictionary *detail = TGReplyDictionary(reply);
		if (!strongSelf)
			return;
		if (error || !detail) {
			[strongSelf.rowDetailsRequested removeObject:key];
			return;
		}
		strongSelf.rowDetails[key] = detail;
		[strongSelf refreshScreen];
	}];
}

- (void)pruneRowDetails {
	NSMutableSet *keep = [NSMutableSet set];
	for (UITableViewCell *raw in ([self.tableView visibleCells] ?: @[])) {
		if (![raw isKindOfClass:[TGChatCell class]])
			continue;
		long long chatId = ((TGChatCell *)raw).chatId;
		if (chatId)
			[keep addObject:@(chatId)];
	}
	for (id key in [self.rowDetails.allKeys copy]) {
		if ([keep containsObject:key])
			continue;
		[self.rowDetails removeObjectForKey:key];
		[self.rowDetailsRequested removeObject:key];
	}
}

- (NSString *)swipeActionTitleForKind:(NSString *)kind chat:(NSDictionary *)chat {
	if ([kind isEqualToString:@"unmute"])
		return TGStr_ChatList_Context_Unmute();
	if ([kind isEqualToString:@"mute"])
		return TGStr_ChatList_Context_Mute();
	if ([kind isEqualToString:@"unarchive"])
		return TGStr_ChatList_Context_Unarchive();
	if ([kind isEqualToString:@"archive"])
		return TGStr_ChatList_Context_Archive();
	return [chat[@"isGroup"] boolValue]
		? TGStr_PeerInfo_AlertLeaveAction()
		: TGStr_Common_Delete();
}

- (NSArray *)swipeActionsForChat:(NSDictionary *)chat {
	NSArray *kinds = TGChatSwipeActionKinds(chat, self.searchResults != nil,
		self.multiSelecting, self.showsArchive);
	if (!kinds.count)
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
	NSDictionary *chat = [self chatShownByCell:cell];
	if (!chat)
		return;

	int64_t chatId = [chat[@"id"] longLongValue];
	if (!chatId)
		return;

	[cell setSwipeActionsVisible:NO animated:YES];
	if (self.openSwipeCell == cell)
		self.openSwipeCell = nil;

	if ([kind isEqualToString:@"unmute"]) {
		__weak typeof(self) weakSelf = self;
		[[TGClient shared] setChat:chatId
					muteForSeconds:0
						completion:^(TDError *error) {
			TGChatListViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[strongSelf showNotificationsAlertWithMessage:TGStr_ChatList_SettingCouldNotBeChangedMessage()];
				return;
			}
			[strongSelf.muteRemaining removeObjectForKey:@(chatId)];
			[strongSelf reload];
		}];
	} else if ([kind isEqualToString:@"mute"]) {
		self.actionChat = chat;
		CGRect rect = [self.tableView rectForRowAtIndexPath:path];
		self.menuPoint = [self.tableView convertPoint:
				CGPointMake(120, CGRectGetMaxY(rect) - 10)
											   toView:self.navigationController.view];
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
	NSDictionary *c = [self chatAtIndexPath:indexPath];
	if (!c)
		return;
	[self fetchRowDetailForChat:c];
	NSString *avatarKey = TGAvatarKeyForChat(c);
	if (avatarKey.length && !self.avatars[avatarKey] &&
		![self.avatarsRequested containsObject:avatarKey])
		[self startAvatarLoadForKey:avatarKey];
}

- (void)tableView:(UITableView *)tableView didEndDisplayingCell:(UITableViewCell *)cell
		   forRowAtIndexPath:(NSIndexPath *)indexPath {
	if (!self.avatarsInFlight.count)
		return;
	NSSet *wanted = [self avatarKeysWanted];
	for (NSString *avatarKey in [self.avatarsInFlight allObjects]) {
		if ([wanted containsObject:avatarKey])
			continue;
		[self.avatarsInFlight removeObject:avatarKey];
		[self.avatarsRequested removeObject:avatarKey];
		NSNumber *fileId = [self avatarFileIdForKey:avatarKey];
		if ([fileId isKindOfClass:[NSNumber class]])
			[[TGClient shared] cancelDownloadOfFile:[fileId longLongValue] onlyIfPending:NO];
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

- (void)chatRowTapped:(NSDictionary *)c {
	TGBeginOpenTimingFromTap();
	if (self.multiSelecting) {
		[self toggleMultiSelectForChat:c];
		return;
	}

	if (self.openSwipeCell) {
		[self closeOpenSwipeCellAnimated:YES];
		return;
	}

	int64_t chatId = [c[@"id"] longLongValue];
	if (!chatId)
		return;
	if (chatId == [[TGClient shared] savedMessagesChatId] && [TGPreferenceFlags savedMessagesShowsTopics]) {
		[self openSavedMessages];
		return;
	}
	if ([c[@"isForum"] boolValue]) {
		TGTopicsViewController *topics = [[TGTopicsViewController alloc] init];
		topics.chatId = chatId;
		topics.chatTitle = TGReplyString(c[@"title"]);
		[self presentChatController:topics];
		return;
	}

	if ([c[@"isAdministeredDirectMessagesGroup"] boolValue]) {
		TGDirectMessagesViewController *topics =
			[[TGDirectMessagesViewController alloc] init];
		topics.chatId = chatId;
		topics.chatTitle = TGReplyString(c[@"title"]);
		[self presentChatController:topics];
		return;
	}

	[self prefetchOpenHistoryForChat:chatId];

	TGChatViewController *vc = [[TGChatViewController alloc] init];
	vc.chatId = chatId;
	vc.chatTitle = TGReplyString(c[@"title"]);
	vc.group = [c[@"isGroup"] boolValue];
	[self presentChatController:vc];
}

- (void)reorderPinnedChatFrom:(NSInteger)from to:(NSInteger)to {
	NSInteger pinned = 0;
	while (pinned < (NSInteger)self.chats.count && [self.chats[pinned][@"isPinned"] boolValue])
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
		NSNumber *key = reordered[i][@"id"];
		if ([key isKindOfClass:[NSNumber class]])
			[ids addObject:key];
	}
	if (!ids.count)
		return;

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] setPinnedChats:ids inList:[self currentListId] completion:^(TDError *error) {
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
static NSString *const kTGChatScrollPositionsKey = @"TGChatScrollPositions";

- (void)prefetchOpenHistoryForChat:(int64_t)chatId {
	if (!chatId)
		return;

	TGClient *client = [TGClient shared];
	NSInteger unreadOnOpen = [client unreadCountInChat:chatId];
	long long lastReadInbox = [client lastReadIncomingMessageInChat:chatId];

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
			dictionaryForKey:[TGAccountManager defaultsKey:kTGChatScrollPositionsKey]];
		NSDictionary *stored = known[[NSString stringWithFormat:@"%lld", chatId]];
		int64_t remembered = [stored[@"m"] longLongValue];
		if (remembered != 0) {
			anchorMessageId = remembered;
			newerWanted = kTGOpenRestoreContextRows;
		}
	}

	[client prefetchLocalHistoryForChat:chatId aroundMessage:anchorMessageId
								  newer:newerWanted
								  limit:kTGOpenHistoryPageLimit];
}

@end

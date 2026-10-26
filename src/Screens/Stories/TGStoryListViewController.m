#import "TGGroupedCaption.h"
#import "TGStoryListViewController.h"
#import "TGIcons.h"
#import "TGStoryPaging.h"
#import "TGStoriesViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Stories.h"
#import "TGClient+Contacts.h"
#import "TGClient+Notifications.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGTheme.h"
#import "RootViewController.h"
#import "TGStoryContactPicker.h"
#import "TGStoryHelpers.h"
#import "TGBusinessLocationPickerViewController.h"
#import "TGAccountManager.h"

#import <CoreLocation/CoreLocation.h>

@implementation TGStoryListViewController {
	UITableView *_tableView;
	NSMutableArray *_rows;
	NSMutableArray *_pinned;
	NSString *_nextOffset;
	NSInteger _fromStoryId;
	BOOL _loading;
	BOOL _loadFailed;
	BOOL _exhausted;
	NSUInteger _loadGeneration;
	NSInteger _archiveTotal;
	NSInteger _profileTotal;
	NSInteger _albumCount;
	NSInteger _closeFriendsCount;
	NSInteger _hiddenCount;
	NSInteger _exceptionCount;
}

+ (void)pushMode:(TGStoryListMode)mode
		  chatId:(int64_t)chatId
		   title:(NSString *)title
			from:(UIViewController *)host {
	TGStoryListViewController *list = [[TGStoryListViewController alloc] init];
	list.mode = mode;
	list.chatId = chatId;
	list.title = title;
	if ([RootViewController isSplitLayoutActive] && [RootViewController pushInDetail:list])
		return;
	if (host.navigationController == nil)
		return;
	[host.navigationController pushViewController:list animated:YES];
}

- (BOOL)isGrouped {
	return self.mode == TGStoryListMenu || self.mode == TGStoryListSettings;
}

- (BOOL)isStoryList {
	return self.mode == TGStoryListArchive || self.mode == TGStoryListProfile ||
		self.mode == TGStoryListAlbum || self.mode == TGStoryListTag ||
		self.mode == TGStoryListVenue || self.mode == TGStoryListLocation;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	_rows = [[NSMutableArray alloc] init];
	_pinned = [[NSMutableArray alloc] init];

	UITableViewStyle style = [self isGrouped]
		? UITableViewStyleGrouped
		: UITableViewStylePlain;
	_tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:style];
	_tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	_tableView.dataSource = self;
	_tableView.delegate = self;
	_tableView.rowHeight = 44.0f;
	_tableView.separatorColor = [[TGTheme shared] separatorColour];
	_tableView.backgroundColor = [[TGTheme shared] listBackgroundColour];
	[self.view addSubview:_tableView];

	if ([self isStoryList] || self.mode == TGStoryListAlbums) {
		UILongPressGestureRecognizer *hold = [[UILongPressGestureRecognizer alloc]
			initWithTarget:self
					action:@selector(rowHeld:)];
		hold.minimumPressDuration = 0.5;
		[_tableView addGestureRecognizer:hold];
	}

	if (self.mode == TGStoryListAlbums) {
		self.navigationItem.rightBarButtonItem =
			[TGIcons headerBarButtonItemWithTitle:TGStr_ChatList_ContextMenuBadgeNew()
											 bold:NO
										   target:self
										   action:@selector(createAlbumPressed)];
	}

	[self reload];
}

- (void)reload {
	_loadGeneration++;
	[_rows removeAllObjects];
	[_pinned removeAllObjects];
	_nextOffset = nil;
	_fromStoryId = 0;
	_loading = NO;
	_exhausted = NO;
	[_tableView reloadData];
	[self loadMore];
}

- (void)showMessage:(NSString *)message {
	[[[TGAlertView alloc] initWithTitle:nil
								message:message
					  cancelButtonTitle:TGStr_Common_OK()
						  okButtonTitle:nil
						completionBlock:nil] show];
}

#pragma mark - loading

- (void)loadMenuCounts {
	__weak TGStoryListViewController *weakSelf = self;
	_exhausted = YES;
	_loading = NO;
	int64_t chatId = self.chatId;
	[[TGClient shared] archivedStoriesInChat:chatId
								 fromStoryId:0
									   limit:1
								  completion:^(NSArray *stories, NSInteger total) {
									  (void)stories;
									  TGStoryListViewController *strongSelf = weakSelf;
									  if (strongSelf == nil)
										  return;
									  strongSelf->_archiveTotal = total;
									  [strongSelf->_tableView reloadData];
								  }];
	[[TGClient shared] profileStoriesInChat:chatId
								fromStoryId:0
									  limit:1
								 completion:^(NSArray *stories, NSArray *pinnedIds, NSInteger total) {
									 (void)stories;
									 (void)pinnedIds;
									 TGStoryListViewController *strongSelf = weakSelf;
									 if (strongSelf == nil)
										 return;
									 strongSelf->_profileTotal = total;
									 [strongSelf->_tableView reloadData];
								 }];
	[[TGClient shared] storyAlbumsInChat:chatId completion:^(NSArray *albums, BOOL failed) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil || failed)
			return;
		strongSelf->_albumCount = (NSInteger)albums.count;
		[strongSelf->_tableView reloadData];
	}];
}

- (void)loadSettingsCounts {
	__weak TGStoryListViewController *weakSelf = self;
	_exhausted = YES;
	_loading = NO;
	[[TGClient shared] closeFriendsWithCompletion:^(NSArray *users, BOOL failed) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil || failed)
			return;
		strongSelf->_closeFriendsCount = (NSInteger)users.count;
		[strongSelf->_tableView reloadData];
	}];
	[[TGClient shared] hiddenStoryPostersWithCompletion:^(NSArray *users) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf->_hiddenCount = (NSInteger)users.count;
		[strongSelf->_tableView reloadData];
	}];
	[[TGClient shared] storyNotificationExceptionsWithCompletion:^(NSArray *chats, BOOL failed) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (failed)
			return;
		strongSelf->_exceptionCount = (NSInteger)chats.count;
		[strongSelf->_tableView reloadData];
	}];
}

- (void (^)(NSArray *stories, BOOL more))appendStoriesHandler {
	NSUInteger generation = _loadGeneration;
	__weak TGStoryListViewController *weakSelf = self;
	return ^(NSArray *stories, BOOL more) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil || strongSelf->_loadGeneration != generation)
			return;
		strongSelf->_loading = NO;
		if ([stories isKindOfClass:[NSArray class]] && stories.count > 0) {
			[strongSelf->_rows addObjectsFromArray:stories];
			NSDictionary *last = [stories objectAtIndex:stories.count - 1];
			strongSelf->_fromStoryId = TGStoryNumber(last, @"id");
		} else {
			more = NO;
		}
		strongSelf->_exhausted = !more;
		[strongSelf->_tableView reloadData];
	};
}

- (void)loadMore {
	if (_loading || _exhausted)
		return;
	_loading = YES;

	if (self.mode == TGStoryListMenu) {
		[self loadMenuCounts];
		return;
	}

	if (self.mode == TGStoryListSettings) {
		[self loadSettingsCounts];
		return;
	}

	void (^appendStories)(NSArray *, BOOL) = [self appendStoriesHandler];

	if (self.mode == TGStoryListArchive) {
		[self loadArchivePageAppending:appendStories];
		return;
	}

	if (self.mode == TGStoryListProfile) {
		[self loadProfilePageAppending:appendStories];
		return;
	}

	if (self.mode == TGStoryListAlbum) {
		[self loadAlbumPageAppending:appendStories];
		return;
	}

	if (self.mode == TGStoryListTag) {
		[self loadTagPageAppending:appendStories];
		return;
	}

	if (self.mode == TGStoryListVenue) {
		[self loadVenuePageAppending:appendStories];
		return;
	}

	if (self.mode == TGStoryListLocation) {
		[self loadLocationPageAppending:appendStories];
		return;
	}

	if (self.mode == TGStoryListForwards) {
		[self loadForwardsPage];
		return;
	}

	if (self.mode == TGStoryListAlbums) {
		[self loadAlbumList];
		return;
	}

	if (self.mode == TGStoryListHidden) {
		[self loadHiddenPosters];
		return;
	}

	if (self.mode == TGStoryListExceptions) {
		[self loadNotificationExceptions];
		return;
	}

	_loading = NO;
	_exhausted = YES;
}

- (void)loadArchivePageAppending:(void (^)(NSArray *stories, BOOL more))appendStories {
	__weak TGStoryListViewController *weakSelf = self;
	[[TGClient shared] archivedStoriesInChat:self.chatId
								 fromStoryId:_fromStoryId
									   limit:30
								  completion:^(NSArray *stories, NSInteger total) {
									  TGStoryListViewController *strongSelf = weakSelf;
									  BOOL more = strongSelf != nil &&
										  TGStoryPageHasMore(strongSelf->_rows.count, stories.count, total);
									  appendStories(stories, more);
								  }];
}

- (void)loadProfilePageAppending:(void (^)(NSArray *stories, BOOL more))appendStories {
	NSUInteger generation = _loadGeneration;
	__weak TGStoryListViewController *weakSelf = self;
	[[TGClient shared] profileStoriesInChat:self.chatId
								fromStoryId:_fromStoryId
									  limit:30
								 completion:^(NSArray *stories, NSArray *pinnedIds, NSInteger total) {
									 TGStoryListViewController *strongSelf = weakSelf;
									 if (strongSelf != nil && strongSelf->_loadGeneration != generation)
										 return;
									 if (strongSelf != nil && [pinnedIds isKindOfClass:[NSArray class]]) {
										 [strongSelf->_pinned removeAllObjects];
										 [strongSelf->_pinned addObjectsFromArray:pinnedIds];
									 }
									 BOOL more = strongSelf != nil &&
										 TGStoryPageHasMore(strongSelf->_rows.count, stories.count, total);
									 appendStories(stories, more);
								 }];
}

- (void)loadAlbumPageAppending:(void (^)(NSArray *stories, BOOL more))appendStories {
	__weak TGStoryListViewController *weakSelf = self;
	NSInteger offset = (NSInteger)_rows.count;
	[[TGClient shared] storiesInAlbum:self.albumId
							   inChat:self.chatId
							   offset:offset
								limit:30
						   completion:^(NSArray *stories, NSInteger total) {
							   TGStoryListViewController *strongSelf = weakSelf;
							   BOOL more = strongSelf != nil &&
								   TGStoryPageHasMore(strongSelf->_rows.count, stories.count, total);
							   appendStories(stories, more);
						   }];
}

- (void)loadTagPageAppending:(void (^)(NSArray *stories, BOOL more))appendStories {
	__weak TGStoryListViewController *weakSelf = self;
	[[TGClient shared] searchStoriesWithTag:(self.tag ?: @"")
							   posterChatId:0
									 offset:_nextOffset
									  limit:20
								 completion:^(NSArray *stories, NSString *nextOffset, NSInteger total) {
									 (void)total;
									 TGStoryListViewController *strongSelf = weakSelf;
									 if (strongSelf == nil)
										 return;
									 strongSelf->_nextOffset = nextOffset;
									 appendStories(stories, nextOffset.length > 0);
								 }];
}

- (void)loadVenuePageAppending:(void (^)(NSArray *stories, BOOL more))appendStories {
	__weak TGStoryListViewController *weakSelf = self;
	[[TGClient shared] searchStoriesAtVenueProvider:(self.venueProvider ?: @"")
											venueId:(self.venueId ?: @"")
		offset:_nextOffset
											  limit:20
										 completion:^(NSArray *stories, NSString *nextOffset, NSInteger total) {
											 (void)total;
											 TGStoryListViewController *strongSelf = weakSelf;
											 if (strongSelf == nil)
												 return;
											 strongSelf->_nextOffset = nextOffset;
											 appendStories(stories, nextOffset.length > 0);
										 }];
}

- (void)loadLocationPageAppending:(void (^)(NSArray *stories, BOOL more))appendStories {
	__weak TGStoryListViewController *weakSelf = self;
	[[TGClient shared] searchStoriesAtCountryCode:(self.locationCountryCode ?: @"")
											state:(self.locationState ?: @"")
		city:(self.locationCity ?: @"")
		street:(self.locationStreet ?: @"")
		offset:_nextOffset
											limit:20
									   completion:^(NSArray *stories, NSString *nextOffset, NSInteger total) {
										   (void)total;
										   TGStoryListViewController *strongSelf = weakSelf;
										   if (strongSelf == nil)
											   return;
										   strongSelf->_nextOffset = nextOffset;
										   appendStories(stories, nextOffset.length > 0);
									   }];
}

- (void)loadForwardsPage {
	__weak TGStoryListViewController *weakSelf = self;
	[[TGClient shared] publicForwardsOfStory:self.storyId
									  inChat:self.chatId
									  offset:_nextOffset
									   limit:20
								  completion:^(NSArray *forwards, NSString *nextOffset) {
									  TGStoryListViewController *strongSelf = weakSelf;
									  if (strongSelf == nil)
										  return;
									  strongSelf->_loading = NO;
									  strongSelf->_nextOffset = nextOffset;
									  if ([forwards isKindOfClass:[NSArray class]])
										  [strongSelf->_rows addObjectsFromArray:forwards];
									  strongSelf->_exhausted = (nextOffset.length == 0 || forwards.count == 0);
									  [strongSelf->_tableView reloadData];
								  }];
}

- (void)loadAlbumList {
	__weak TGStoryListViewController *weakSelf = self;
	[[TGClient shared] storyAlbumsInChat:self.chatId completion:^(NSArray *albums, BOOL failed) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf->_loading = NO;
		strongSelf->_exhausted = YES;
		strongSelf->_loadFailed = failed;
		if ([albums isKindOfClass:[NSArray class]])
			[strongSelf->_rows addObjectsFromArray:albums];
		[strongSelf->_tableView reloadData];
	}];
}

- (void)loadHiddenPosters {
	__weak TGStoryListViewController *weakSelf = self;
	[[TGClient shared] hiddenStoryPostersWithCompletion:^(NSArray *users) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf->_loading = NO;
		strongSelf->_exhausted = YES;
		if ([users isKindOfClass:[NSArray class]])
			[strongSelf->_rows addObjectsFromArray:users];
		[strongSelf->_tableView reloadData];
	}];
}

- (void)loadNotificationExceptions {
	__weak TGStoryListViewController *weakSelf = self;
	[[TGClient shared] storyNotificationExceptionsWithCompletion:^(NSArray *chats, BOOL failed) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf->_loading = NO;
		strongSelf->_exhausted = YES;
		strongSelf->_loadFailed = failed;
		if (!failed && [chats isKindOfClass:[NSArray class]])
			[strongSelf->_rows addObjectsFromArray:chats];
		[strongSelf->_tableView reloadData];
	}];
}

#pragma mark - table

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	(void)tableView;
	if (self.mode == TGStoryListMenu)
		return 2;
	if (self.mode == TGStoryListSettings)
		return 3;
	return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	(void)tableView;
	if (self.mode == TGStoryListMenu)
		return section == 0 ? 4 : 1;
	if (self.mode == TGStoryListSettings)
		return 2;
	return (NSInteger)_rows.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	(void)tableView;
	if (self.mode != TGStoryListSettings)
		return nil;
	if (section == 0)
		return TGStr_Notification_Exceptions_StoriesHeader();
	if (section == 1)
		return TGStr_Stories_PreloadStories();
	return TGStr_PrivacySettings_PrivacyTitle();
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
	NSString *title = [self tableView:tableView titleForHeaderInSection:section];
	return [[TGTheme shared] groupedHeaderHeightForTitle:title];
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	NSString *title = [self tableView:tableView titleForHeaderInSection:section];
	return [[TGTheme shared] groupedHeaderViewWithTitle:title width:tableView.bounds.size.width];
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
	(void)tableView;
	if (self.mode == TGStoryListSettings && section == 1)
		return TGStr_Stories_PreloadStoriesFooter();
	return nil;
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
	return TGGroupedTableFooterHeight(tableView, [self tableView:tableView titleForFooterInSection:section]);
}

- (UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {
	return TGGroupedTableFooterView(tableView, [self tableView:tableView titleForFooterInSection:section]);
}

- (NSString *)reactionSource {
	NSString *value = [[NSUserDefaults standardUserDefaults]
		stringForKey:[TGAccountManager defaultsKey:@"TGStoryReactionSource"]];
	return value.length > 0 ? value : @"all";
}

- (NSString *)reactionSourceTitle {
	NSString *source = [self reactionSource];
	if ([source isEqualToString:@"contacts"])
		return TGStr_PrivacySettings_LastSeenContacts();
	if ([source isEqualToString:@"none"])
		return TGStr_PrivacySettings_LastSeenNobody();
	return TGStr_PrivacySettings_LastSeenEverybody();
}

- (BOOL)preloadOnNetwork:(NSString *)type {
	NSString *key = [TGAccountManager defaultsKey:[@"TGStoryPreload_" stringByAppendingString:type]];
	return [[NSUserDefaults standardUserDefaults] boolForKey:key];
}

- (NSString *)forwardTitleForRow:(NSDictionary *)row {
	NSString *title = TGStoryString(row, @"title");
	if (title.length > 0)
		return title;
	NSString *resolved = [[TGClient shared] titleForChatId:TGStoryChatId(row, @"chatId")];
	return resolved.length > 0 ? resolved : TGStr_Contacts_UnknownName();
}

- (NSString *)storySummary:(NSDictionary *)story {
	NSString *caption = TGStoryString(story, @"caption");
	if (caption.length > 0)
		return caption;
	NSString *kind = TGStoryString(story, @"kind");
	if ([kind isEqualToString:@"video"])
		return TGStr_Message_Video();
	if ([kind isEqualToString:@"live"])
		return TGStr_Story_Camera_Live();
	return TGStr_Message_Photo();
}

- (UITableViewCell *)menuCellIn:(UITableView *)tableView indexPath:(NSIndexPath *)indexPath {
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"menu"];
	if (cell == nil)
		cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1
									  reuseIdentifier:@"menu"];
	cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
	cell.accessoryView = nil;
	cell.detailTextLabel.text = @"";

	if (indexPath.section == 1) {
		cell.textLabel.text = TGStr_Stories_StorySettings();
		[[TGTheme shared] styleCell:cell];
		return cell;
	}

	if (indexPath.row == 0) {
		cell.textLabel.text = TGStr_ChatList_Context_Archive();
		cell.detailTextLabel.text = [NSString stringWithFormat:@"%d", (int)_archiveTotal];
	} else if (indexPath.row == 1) {
		cell.textLabel.text = TGStr_StoryList_TitleSaved();
		cell.detailTextLabel.text = [NSString stringWithFormat:@"%d", (int)_profileTotal];
	} else if (indexPath.row == 2) {
		cell.textLabel.text = TGStr_SearchImages_Title();
		cell.detailTextLabel.text = [NSString stringWithFormat:@"%d", (int)_albumCount];
	} else {
		cell.textLabel.text = TGStr_Stories_SearchByLocation();
	}
	[[TGTheme shared] styleCell:cell];
	return cell;
}

- (UITableViewCell *)settingsCellIn:(UITableView *)tableView indexPath:(NSIndexPath *)indexPath {
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"setting"];
	if (cell == nil)
		cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1
									  reuseIdentifier:@"setting"];
	cell.accessoryType = UITableViewCellAccessoryNone;
	cell.accessoryView = nil;
	cell.detailTextLabel.text = @"";
	cell.selectionStyle = UITableViewCellSelectionStyleBlue;

	if (indexPath.section == 0) {
		if (indexPath.row == 0) {
			cell.textLabel.text = TGStr_PeerInfo_AllowedReactions_Title();
			cell.detailTextLabel.text = [self reactionSourceTitle];
		} else {
			cell.textLabel.text = TGStr_Notifications_MessageNotificationsExceptions();
			cell.detailTextLabel.text = [NSString stringWithFormat:@"%d", (int)_exceptionCount];
			cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
		}
	} else if (indexPath.section == 1) {
		NSString *type = indexPath.row == 0 ? @"mobile" : @"wifi";
		cell.textLabel.text = indexPath.row == 0 ? TGStr_NetworkUsageSettings_Cellular() : TGStr_NetworkUsageSettings_Wifi();
		UISwitch *toggle = [[UISwitch alloc] initWithFrame:CGRectZero];
		toggle.tag = indexPath.row == 0 ? 1 : 2;
		toggle.on = [self preloadOnNetwork:type];
		[toggle addTarget:self
					  action:@selector(preloadToggled:)
			forControlEvents:UIControlEventValueChanged];
		cell.accessoryView = toggle;
		cell.selectionStyle = UITableViewCellSelectionStyleNone;
	} else {
		if (indexPath.row == 0) {
			cell.textLabel.text = TGStr_PrivacySettings_LastSeenCloseFriends();
			cell.detailTextLabel.text = [NSString stringWithFormat:@"%d", (int)_closeFriendsCount];
		} else {
			cell.textLabel.text = TGStr_Story_Privacy_ExcludedPeople();
			cell.detailTextLabel.text = [NSString stringWithFormat:@"%d", (int)_hiddenCount];
			cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
		}
	}

	[[TGTheme shared] styleCell:cell];
	return cell;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (self.mode == TGStoryListMenu)
		return [self menuCellIn:tableView indexPath:indexPath];
	if (self.mode == TGStoryListSettings)
		return [self settingsCellIn:tableView indexPath:indexPath];

	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"row"];
	if (cell == nil)
		cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle
									  reuseIdentifier:@"row"];
	cell.accessoryType = UITableViewCellAccessoryNone;

	if (indexPath.row >= (NSInteger)_rows.count)
		return cell;
	NSDictionary *row = [_rows objectAtIndex:(NSUInteger)indexPath.row];

	if (self.mode == TGStoryListAlbums) {
		cell.textLabel.text = TGStoryString(row, @"name");
		cell.detailTextLabel.text = @"";
		cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
	} else if (self.mode == TGStoryListHidden || self.mode == TGStoryListExceptions) {
		NSString *name = TGStoryString(row, @"name");
		if (name.length == 0)
			name = TGStoryString(row, @"title");
		cell.textLabel.text = name;
		cell.detailTextLabel.text = @"";
	} else if (self.mode == TGStoryListForwards) {
		cell.textLabel.text = [self forwardTitleForRow:row];
		cell.detailTextLabel.text = TGStoryAgeText((int)TGStoryNumber(row, @"date"));
		if (TGStoryFlag(row, @"isStory"))
			cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
	} else {
		cell.textLabel.text = [self storySummary:row];
		NSString *age = TGStoryAgeText((int)TGStoryNumber(row, @"date"));
		BOOL isPinned = [_pinned containsObject:[NSNumber numberWithInteger:TGStoryNumber(row, @"id")]];
		cell.detailTextLabel.text = isPinned
			? TGStr_Message_PinnedTextMessage(age)
			: age;
	}

	[[TGTheme shared] styleCell:cell];

	if (indexPath.row + 5 >= (NSInteger)_rows.count)
		[self loadMore];
	return cell;
}

#pragma mark - selection

- (void)selectMenuRowAtIndexPath:(NSIndexPath *)indexPath {
	if (indexPath.section == 1) {
		[TGStoryListViewController pushMode:TGStoryListSettings
									 chatId:self.chatId
									  title:TGStr_Stories_StorySettings()
									   from:self];
		return;
	}
	if (indexPath.row == 0)
		[TGStoryListViewController pushMode:TGStoryListArchive
									 chatId:self.chatId
									  title:TGStr_ChatList_Context_Archive()
									   from:self];
	else if (indexPath.row == 1)
		[TGStoryListViewController pushMode:TGStoryListProfile
									 chatId:self.chatId
									  title:TGStr_StoryList_TitleSaved()
									   from:self];
	else if (indexPath.row == 2)
		[TGStoryListViewController pushMode:TGStoryListAlbums
									 chatId:self.chatId
									  title:TGStr_SearchImages_Title()
									   from:self];
	else
		[self promptSearchByLocation];
}

- (void)promptSearchByLocation {
	TGBusinessLocationPickerViewController *picker =
		[[TGBusinessLocationPickerViewController alloc] initWithHasPoint:NO latitude:0 longitude:0];
	__weak TGStoryListViewController *weakSelf = self;
	picker.onPicked = ^(double latitude, double longitude) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf resolveLocationSearchAtLatitude:latitude longitude:longitude];
	};
	[self.navigationController pushViewController:picker animated:YES];
}

- (void)resolveLocationSearchAtLatitude:(double)latitude longitude:(double)longitude {
	CLGeocoder *geocoder = [[CLGeocoder alloc] init];
	CLLocation *location = [[CLLocation alloc] initWithLatitude:latitude longitude:longitude];
	__weak TGStoryListViewController *weakSelf = self;
	[geocoder reverseGeocodeLocation:location completionHandler:^(NSArray *placemarks, NSError *error) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (!strongSelf || strongSelf.navigationController == nil)
			return;
		CLPlacemark *placemark = placemarks.count ? [placemarks objectAtIndex:0] : nil;
		if (error != nil || placemark == nil || !placemark.locality.length) {
			[TGSnackbar showInView:strongSelf.view
							   text:TGStr_Chat_LocationIsNotAvailable()
							seconds:3
						   onCommit:nil];
			return;
		}
		TGStoryListViewController *list = [[TGStoryListViewController alloc] init];
		list.mode = TGStoryListLocation;
		list.locationCountryCode = placemark.ISOcountryCode;
		list.locationState = placemark.administrativeArea;
		list.locationCity = placemark.locality;
		list.locationStreet = placemark.thoroughfare;
		list.title = placemark.locality;
		[strongSelf.navigationController pushViewController:list animated:YES];
	}];
}

- (void)selectSettingsRowAtIndexPath:(NSIndexPath *)indexPath {
	if (indexPath.section == 0 && indexPath.row == 0) {
		[self askReactionSource];
		return;
	}
	if (indexPath.section == 0 && indexPath.row == 1) {
		[TGStoryListViewController pushMode:TGStoryListExceptions
									 chatId:self.chatId
									  title:TGStr_Notifications_MessageNotificationsExceptions()
									   from:self];
		return;
	}
	if (indexPath.section == 2 && indexPath.row == 0) {
		[self editCloseFriends];
		return;
	}
	if (indexPath.section == 2 && indexPath.row == 1) {
		[TGStoryListViewController pushMode:TGStoryListHidden
									 chatId:self.chatId
									  title:TGStr_Story_Privacy_ExcludedPeople()
									   from:self];
	}
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];

	if (self.mode == TGStoryListMenu) {
		[self selectMenuRowAtIndexPath:indexPath];
		return;
	}

	if (self.mode == TGStoryListSettings) {
		[self selectSettingsRowAtIndexPath:indexPath];
		return;
	}

	if (indexPath.row >= (NSInteger)_rows.count)
		return;
	NSDictionary *row = [_rows objectAtIndex:(NSUInteger)indexPath.row];

	if (self.mode == TGStoryListAlbums) {
		TGStoryListViewController *list = [[TGStoryListViewController alloc] init];
		list.mode = TGStoryListAlbum;
		list.chatId = self.chatId;
		list.albumId = TGStoryNumber(row, @"id");
		list.title = TGStoryString(row, @"name");
		[self.navigationController pushViewController:list animated:YES];
		return;
	}

	if (self.mode == TGStoryListHidden) {
		[self unhidePoster:row];
		return;
	}

	if (self.mode == TGStoryListExceptions) {
		[self askMutingForChat:row];
		return;
	}

	if (self.mode == TGStoryListForwards) {
		if (!TGStoryFlag(row, @"isStory"))
			return;
		[self openStory:TGStoryNumber(row, @"storyId")
				 inChat:TGStoryChatId(row, @"chatId")
				   name:[self forwardTitleForRow:row]];
		return;
	}

	[self openStory:TGStoryNumber(row, @"id")
			 inChat:(TGStoryChatId(row, @"chatId") != 0 ? TGStoryChatId(row, @"chatId") : self.chatId)
			   name:self.title];
}

- (void)openStory:(NSInteger)storyId inChat:(int64_t)chatId name:(NSString *)name {
	if (storyId == 0 || chatId == 0)
		return;
	NSArray *ids = [NSArray arrayWithObject:[NSNumber numberWithInteger:storyId]];
	TGStoriesViewController *viewer =
		[[TGStoriesViewController alloc] initWithChatId:chatId storyIds:ids startIndex:0];
	viewer.posterName = name;
	[self.navigationController pushViewController:viewer animated:YES];
}

#pragma mark - settings actions

- (void)preloadToggled:(UISwitch *)toggle {
	NSString *type = (toggle.tag == 1) ? @"mobile" : @"wifi";
	NSString *key = [TGAccountManager defaultsKey:[@"TGStoryPreload_" stringByAppendingString:type]];
	BOOL desired = toggle.on;
	[[NSUserDefaults standardUserDefaults] setBool:desired forKey:key];
	[[NSUserDefaults standardUserDefaults] synchronize];

	__weak TGStoryListViewController *weakSelf = self;
	__weak UISwitch *weakToggle = toggle;
	[[TGClient shared] setStoryPreloading:desired
								 onNetwork:type
								completion:^(BOOL ok) {
		if (ok)
			return;
		TGStoryListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[[NSUserDefaults standardUserDefaults] setBool:!desired forKey:key];
		[[NSUserDefaults standardUserDefaults] synchronize];
		weakToggle.on = !desired;
		[strongSelf showMessage:TGStr_Toast_CouldNotChangeStoryPreload()];
	}];
}

- (void)askReactionSource {
	NSArray *titles = [NSArray arrayWithObjects:
			TGStr_PrivacySettings_LastSeenEverybody(),
			TGStr_PrivacySettings_LastSeenContacts(),
			TGStr_PrivacySettings_LastSeenNobody(), nil];
	NSArray *values = [NSArray arrayWithObjects:@"all", @"contacts", @"none", nil];

	NSMutableArray *actions = [[NSMutableArray alloc] init];
	for (NSString *title in titles)
		[actions addObject:[[TGActionSheetAction alloc] initWithTitle:title action:title]];

	__weak TGStoryListViewController *weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:TGStr_Notifications_Reactions_SheetTitleStories()
						 actions:actions
					 actionBlock:^(id target, NSString *action) {
						 (void)target;
						 TGStoryListViewController *strongSelf = weakSelf;
						 if (strongSelf == nil)
							 return;
						 NSInteger index = [titles indexOfObject:action];
						 if (index == NSNotFound)
							 return;
						 NSString *source = [values objectAtIndex:index];
						 NSString *defaultsKey = [TGAccountManager defaultsKey:@"TGStoryReactionSource"];
						 NSString *previousSource = [[NSUserDefaults standardUserDefaults] stringForKey:defaultsKey];
						 [[NSUserDefaults standardUserDefaults] setObject:source forKey:defaultsKey];
						 [[NSUserDefaults standardUserDefaults] synchronize];
						 [strongSelf->_tableView reloadData];
						 [[TGClient shared] setStoryReactionNotificationSource:source
																	 completion:^(BOOL ok) {
							 if (ok)
								 return;
							 TGStoryListViewController *innerSelf = weakSelf;
							 if (!innerSelf)
								 return;
							 [[NSUserDefaults standardUserDefaults] setObject:previousSource forKey:defaultsKey];
							 [[NSUserDefaults standardUserDefaults] synchronize];
							 [innerSelf->_tableView reloadData];
							 [innerSelf showMessage:TGStr_Toast_CouldNotChangeReactionNotifications()];
						 }];
					 }
						  target:self];
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)editCloseFriends {
	__weak TGStoryListViewController *weakSelf = self;
	[[TGClient shared] closeFriendsWithCompletion:^(NSArray *users, BOOL failed) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (failed) {
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGStr_Toast_CouldNotLoadCloseFriends()
						   seconds:2
						  onCommit:nil];
			return;
		}

		NSMutableArray *current = [[NSMutableArray alloc] init];
		for (NSDictionary *user in users) {
			if ([user isKindOfClass:[NSDictionary class]])
				[current addObject:[NSNumber numberWithLongLong:TGStoryChatId(user, @"id")]];
		}

		[TGStoryContactPicker presentFrom:strongSelf
									title:TGStr_PrivacySettings_LastSeenCloseFriends()
							  preselected:current
								   picked:^(NSArray *userIds) {
									   TGStoryListViewController *innerSelf = weakSelf;
									   if (innerSelf == nil || userIds == nil)
										   return;
									   [[TGClient shared] setCloseFriends:userIds completion:^(BOOL ok) {
										   TGStoryListViewController *doneSelf = weakSelf;
										   if (doneSelf == nil)
											   return;
										   if (!ok) {
											   [TGSnackbar showInView:doneSelf.navigationController.view
																  text:TGStr_Toast_CouldNotSaveCloseFriends()
															   seconds:2
															  onCommit:nil];
											   return;
										   }
										   doneSelf->_closeFriendsCount = (NSInteger)userIds.count;
										   [doneSelf->_tableView reloadData];
									   }];
								   }];
	}];
}

- (void)unhidePoster:(NSDictionary *)user {
	int64_t userId = TGStoryChatId(user, @"id");
	if (userId == 0)
		return;
	BOOL isChat = [user[@"isChat"] boolValue];
	NSString *name = TGStoryString(user, @"name");
	__weak TGStoryListViewController *weakSelf = self;
	[TGSnackbar showInView:self.navigationController.view
					  text:TGStr_StoryFeed_TooltipUnarchive(name)
				   seconds:5
				  onCommit:^{
					  [[TGClient shared] setStorySender:userId
												 isChat:isChat
										  storiesHidden:NO
										   completion:^(BOOL ok) {
						  TGStoryListViewController *strongSelf = weakSelf;
						  if (!strongSelf)
							  return;
						  if (!ok) {
							  [strongSelf showMessage:TGStr_Toast_CouldNotUnhideStories()];
							  return;
						  }
						  [strongSelf reload];
					  }];
				  }];
}

- (void)askMutingForChat:(NSDictionary *)chat {
	int64_t chatId = TGStoryChatId(chat, @"id");
	if (chatId == 0)
		return;

	NSArray *actions = [NSArray arrayWithObjects:
			[[TGActionSheetAction alloc] initWithTitle:TGStr_StoryFeed_ContextNotifyOff() action:@"mute"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_StoryFeed_ContextNotifyOn() action:@"unmute"], nil];

	__weak TGStoryListViewController *weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:TGStoryString(chat, @"title")
						 actions:actions
					 actionBlock:^(id target, NSString *action) {
						 (void)target;
						 [[TGClient shared] setChat:chatId storiesMuted:[action isEqualToString:@"mute"]];
						 [weakSelf reload];
					 }
						  target:self];
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

#pragma mark - albums

- (void)createAlbumPressed {
	__weak TGStoryListViewController *weakSelf = self;
	TGAlertView *alert = nil;
	__block __weak TGAlertView *weakAlert = nil;
	void (^created)(NSDictionary *) = ^(NSDictionary *album) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (![album isKindOfClass:[NSDictionary class]]) {
			[strongSelf showMessage:TGStr_Stories_CouldNotCreateTheAlbum()];
			return;
		}
		[strongSelf reload];
	};
	void (^entered)(bool) = ^(bool okButtonPressed) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil || !okButtonPressed)
			return;
		NSString *name = nil;
		if ([weakAlert respondsToSelector:@selector(textFieldAtIndex:)])
			name = [weakAlert textFieldAtIndex:0].text;
		if (name.length == 0)
			return;
		NSArray *empty = [NSArray array];
		[[TGClient shared] createStoryAlbumInChat:strongSelf.chatId name:name storyIds:empty completion:created];
	};
	alert = [[TGAlertView alloc] initWithTitle:nil
									   message:TGStr_Stories_CreateAlbum_Placeholder()
							 cancelButtonTitle:TGStr_Common_Cancel()
								 okButtonTitle:TGStr_Common_Create()
							   completionBlock:entered];
	weakAlert = alert;
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)])
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert show];
}

- (void)renameAlbum:(NSDictionary *)album {
	NSInteger albumId = TGStoryNumber(album, @"id");
	__weak TGStoryListViewController *weakSelf = self;
	TGAlertView *alert = nil;
	__block __weak TGAlertView *weakAlert = nil;
	void (^renamed)(NSDictionary *) = ^(NSDictionary *updated) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (![updated isKindOfClass:[NSDictionary class]]) {
			[strongSelf showMessage:TGStr_Stories_CouldNotRenameTheAlbum()];
			return;
		}
		[strongSelf reload];
	};
	void (^entered)(bool) = ^(bool okButtonPressed) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil || !okButtonPressed)
			return;
		NSString *name = nil;
		if ([weakAlert respondsToSelector:@selector(textFieldAtIndex:)])
			name = [weakAlert textFieldAtIndex:0].text;
		if (name.length == 0)
			return;
		[[TGClient shared] renameStoryAlbum:albumId inChat:strongSelf.chatId name:name completion:renamed];
	};
	alert = [[TGAlertView alloc] initWithTitle:nil
									   message:TGStr_Stories_CreateAlbum_Placeholder()
							 cancelButtonTitle:TGStr_Common_Cancel()
								 okButtonTitle:TGStr_Conversation_LinkDialogSave()
							   completionBlock:entered];
	weakAlert = alert;
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)]) {
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
		[alert textFieldAtIndex:0].text = TGStoryString(album, @"name");
	}
	[alert show];
}

- (void)deleteAlbum:(NSDictionary *)album {
	NSInteger albumId = TGStoryNumber(album, @"id");
	int64_t chatId = self.chatId;
	__weak TGStoryListViewController *weakSelf = self;
	[[[TGAlertView alloc] initWithTitle:nil
								message:TGStr_Stories_DeleteAlbum_Confirmation(TGStoryString(album, @"name") ?: @"")
					  cancelButtonTitle:TGStr_Common_Cancel()
						  okButtonTitle:TGStr_Common_Delete()
						completionBlock:^(bool okButtonPressed) {
							if (!okButtonPressed)
								return;
							[[TGClient shared] deleteStoryAlbum:albumId
														  inChat:chatId
													  completion:^(BOOL ok) {
								TGStoryListViewController *strongSelf = weakSelf;
								if (!strongSelf)
									return;
								if (!ok)
									[strongSelf showMessage:TGStr_Stories_CouldNotDeleteTheAlbum()];
								[strongSelf reload];
							}];
						}] show];
}

- (void)moveAlbumUp:(NSUInteger)index {
	if (index == 0 || index >= _rows.count)
		return;
	NSMutableArray *ordered = [_rows mutableCopy];
	id album = [ordered objectAtIndex:index];
	[ordered removeObjectAtIndex:index];
	[ordered insertObject:album atIndex:index - 1];

	NSMutableArray *ids = [[NSMutableArray alloc] init];
	for (NSDictionary *entry in ordered)
		[ids addObject:[NSNumber numberWithInteger:TGStoryNumber(entry, @"id")]];

	__weak TGStoryListViewController *weakSelf = self;
	[[TGClient shared] reorderStoryAlbums:ids
									inChat:self.chatId
								completion:^(BOOL ok) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!ok) {
			[strongSelf showMessage:TGStr_Stories_CouldNotReorderTheAlbum()];
			[strongSelf reload];
			return;
		}
		[strongSelf->_rows removeAllObjects];
		[strongSelf->_rows addObjectsFromArray:ordered];
		[strongSelf->_tableView reloadData];
	}];
}

- (void)moveStoryUp:(NSUInteger)index {
	if (index == 0 || index >= _rows.count)
		return;
	NSMutableArray *ordered = [_rows mutableCopy];
	id story = [ordered objectAtIndex:index];
	[ordered removeObjectAtIndex:index];
	[ordered insertObject:story atIndex:index - 1];

	NSMutableArray *ids = [[NSMutableArray alloc] init];
	for (NSDictionary *entry in ordered)
		[ids addObject:[NSNumber numberWithInteger:TGStoryNumber(entry, @"id")]];

	__weak TGStoryListViewController *weakSelf = self;
	[[TGClient shared] reorderStories:ids
							  inAlbum:self.albumId
							   inChat:self.chatId
						   completion:^(NSDictionary *album) {
							   TGStoryListViewController *strongSelf = weakSelf;
							   if (strongSelf == nil)
								   return;
							   if (![album isKindOfClass:[NSDictionary class]]) {
								   [strongSelf showMessage:TGStr_Stories_CouldNotReorderTheAlbum()];
								   [strongSelf reload];
								   return;
							   }
							   [strongSelf->_rows removeAllObjects];
							   [strongSelf->_rows addObjectsFromArray:ordered];
							   [strongSelf->_tableView reloadData];
						   }];
}

- (void)addStoryToAlbum:(NSInteger)storyId {
	int64_t chatId = self.chatId;
	__weak TGStoryListViewController *weakSelf = self;
	[[TGClient shared] storyAlbumsInChat:chatId completion:^(NSArray *albums, BOOL failed) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (failed) {
			[strongSelf showMessage:TGStr_Stories_AlbumsLoadFailed()];
			return;
		}
		if (![albums isKindOfClass:[NSArray class]] || albums.count == 0) {
			[strongSelf showMessage:TGStr_Stories_NoAlbumsYet()];
			return;
		}

		[strongSelf presentAlbumChooser:albums forStoryId:storyId inChat:chatId];
	}];
}

- (void)presentAlbumChooser:(NSArray *)albums
				 forStoryId:(NSInteger)storyId
					 inChat:(int64_t)chatId {
	NSMutableArray *actions = [[NSMutableArray alloc] init];
	NSMutableDictionary *byTitle = [[NSMutableDictionary alloc] init];
	for (NSDictionary *album in albums) {
		if (![album isKindOfClass:[NSDictionary class]])
			continue;
		NSString *name = TGStoryString(album, @"name");
		if (name.length == 0)
			continue;
		[byTitle setObject:[NSNumber numberWithInteger:TGStoryNumber(album, @"id")] forKey:name];
		[actions addObject:[[TGActionSheetAction alloc] initWithTitle:name action:name]];
	}
	if (actions.count == 0) {
		[self showMessage:TGStr_Stories_NoAlbumsYet()];
		return;
	}

	__weak TGStoryListViewController *weakSelf = self;
	void (^added)(NSDictionary *) = ^(NSDictionary *album) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		BOOL ok = [album isKindOfClass:[NSDictionary class]];
		[strongSelf showMessage:ok ? TGStr_Stories_ToastAddedToFolder(1)
							 : TGStr_Stories_CouldNotAddToTheAlbum()];
	};
	void (^chosen)(id, NSString *) = ^(id target, NSString *action) {
		(void)target;
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		NSNumber *albumId = [byTitle objectForKey:action];
		if (albumId == nil)
			return;
		NSArray *ids = [NSArray arrayWithObject:[NSNumber numberWithInteger:storyId]];
		[[TGClient shared] addStories:ids toAlbum:[albumId integerValue] inChat:chatId completion:added];
	};
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:TGStr_Stories_MenuAddToAlbum()
						 actions:actions
					 actionBlock:chosen
						  target:self];
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)removeStoryFromAlbum:(NSInteger)storyId {
	__weak TGStoryListViewController *weakSelf = self;
	[[TGClient shared] removeStories:[NSArray arrayWithObject:[NSNumber numberWithInteger:storyId]]
						   fromAlbum:self.albumId
							  inChat:self.chatId
						  completion:^(NSDictionary *album) {
							  TGStoryListViewController *strongSelf = weakSelf;
							  if (strongSelf == nil)
								  return;
							  if (![album isKindOfClass:[NSDictionary class]]) {
								  [strongSelf showMessage:TGStr_Stories_CouldNotRemoveTheStory()];
								  return;
							  }
							  [strongSelf reload];
						  }];
}

- (void)togglePinnedForStory:(NSInteger)storyId {
	NSNumber *key = [NSNumber numberWithInteger:storyId];
	NSMutableArray *ids = [_pinned mutableCopy];
	if ([ids containsObject:key])
		[ids removeObject:key];
	else
		[ids insertObject:key atIndex:0];

	NSArray *previousPinned = [_pinned copy];
	[_pinned removeAllObjects];
	[_pinned addObjectsFromArray:ids];
	[_tableView reloadData];

	__weak TGStoryListViewController *weakSelf = self;
	[[TGClient shared] setPinnedStories:ids
								  inChat:self.chatId
							  completion:^(BOOL ok) {
		if (ok)
			return;
		TGStoryListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf->_pinned removeAllObjects];
		[strongSelf->_pinned addObjectsFromArray:previousPinned];
		[strongSelf->_tableView reloadData];
		[strongSelf showMessage:TGStr_Stories_CouldNotPinTheStory()];
	}];
}

#pragma mark - long press

- (NSMutableArray *)heldRowActionsForStory:(NSDictionary *)row {
	NSMutableArray *actions = [[NSMutableArray alloc] init];
	NSInteger storyId = TGStoryNumber(row, @"id");
	BOOL canAddToAlbum = TGStoryFlag(row, @"canAddToAlbum");

	if (self.mode == TGStoryListProfile) {
		BOOL isPinned = [_pinned containsObject:[NSNumber numberWithInteger:storyId]];
		NSString *pinTitle = isPinned ? TGStr_ChatList_Context_Unpin() : TGStr_StoryList_ItemAction_Pin();
		TGActionSheetAction *sheetAction = [[TGActionSheetAction alloc] initWithTitle:pinTitle action:@"pin"];
		[actions addObject:sheetAction];
		if (canAddToAlbum) {
			sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Stories_MenuAddToAlbum() action:@"album"];
			[actions addObject:sheetAction];
		}
		sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Story_Context_RemoveFromProfile() action:@"unprofile" type:TGActionSheetActionTypeDestructive];
		[actions addObject:sheetAction];
	} else if (self.mode == TGStoryListArchive) {
		TGActionSheetAction *sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_StoryList_SaveToProfile() action:@"profile"];
		[actions addObject:sheetAction];
		if (canAddToAlbum) {
			sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Stories_MenuAddToAlbum() action:@"album"];
			[actions addObject:sheetAction];
		}
	} else if (self.mode == TGStoryListAlbum) {
		TGActionSheetAction *sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Conversation_MessageOptionsLinkMoveUp() action:@"up"];
		[actions addObject:sheetAction];
		sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Stories_MenuRemoveFromAlbum() action:@"remove" type:TGActionSheetActionTypeDestructive];
		[actions addObject:sheetAction];
	} else if (self.mode == TGStoryListAlbums) {
		TGActionSheetAction *sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_PeerInfo_Gifts_RenameCollection() action:@"rename"];
		[actions addObject:sheetAction];
		sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Conversation_MessageOptionsLinkMoveUp() action:@"albumup"];
		[actions addObject:sheetAction];
		sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Stories_MenuDeleteAlbum() action:@"deletealbum" type:TGActionSheetActionTypeDestructive];
		[actions addObject:sheetAction];
	}

	return actions;
}

- (void)rowHeld:(UILongPressGestureRecognizer *)recognizer {
	if (recognizer.state != UIGestureRecognizerStateBegan)
		return;

	CGPoint point = [recognizer locationInView:_tableView];
	NSIndexPath *indexPath = [_tableView indexPathForRowAtPoint:point];
	if (indexPath == nil || indexPath.row >= (NSInteger)_rows.count)
		return;

	NSInteger index = (NSUInteger)indexPath.row;
	NSDictionary *row = [_rows objectAtIndex:index];
	NSInteger storyId = TGStoryNumber(row, @"id");

	NSArray *actions = [self heldRowActionsForStory:row];

	if (actions.count == 0)
		return;

	__weak TGStoryListViewController *weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:nil
						 actions:actions
					 actionBlock:^(id target, NSString *action) {
						 (void)target;
						 TGStoryListViewController *strongSelf = weakSelf;
						 if (strongSelf == nil)
							 return;

						 if ([action isEqualToString:@"pin"])
							 [strongSelf togglePinnedForStory:storyId];
						 else if ([action isEqualToString:@"album"])
							 [strongSelf addStoryToAlbum:storyId];
						 else if ([action isEqualToString:@"unprofile"]) {
							 [[TGClient shared] setStory:storyId
												   inChat:strongSelf.chatId
												onProfile:NO
											   completion:^(BOOL ok) {
								 TGStoryListViewController *innerSelf = weakSelf;
								 if (!innerSelf)
									 return;
								 if (!ok) {
									 [innerSelf showMessage:TGStr_Toast_CouldNotRemoveStoryFromProfile()];
									 return;
								 }
								 [innerSelf reload];
							 }];
						 } else if ([action isEqualToString:@"profile"]) {
							 [[TGClient shared] setStory:storyId
												   inChat:strongSelf.chatId
												onProfile:YES
											   completion:^(BOOL ok) {
								 TGStoryListViewController *innerSelf = weakSelf;
								 if (!innerSelf)
									 return;
								 if (!ok) {
									 [innerSelf showMessage:TGStr_Toast_CouldNotSaveStoryToProfile()];
									 return;
								 }
								 [innerSelf showMessage:TGStr_Story_ToastSavedToProfileTitle()];
							 }];
						 } else if ([action isEqualToString:@"up"])
							 [strongSelf moveStoryUp:index];
						 else if ([action isEqualToString:@"remove"])
							 [strongSelf removeStoryFromAlbum:storyId];
						 else if ([action isEqualToString:@"rename"])
							 [strongSelf renameAlbum:row];
						 else if ([action isEqualToString:@"albumup"])
							 [strongSelf moveAlbumUp:index];
						 else if ([action isEqualToString:@"deletealbum"])
							 [strongSelf deleteAlbum:row];
					 }
						  target:self];
	[sheet tg_showFromRect:[_tableView cellForRowAtIndexPath:indexPath].frame inView:_tableView];
}

@end

#import "TGStoryListViewController.h"
#import "TGIcons.h"
#import "TGStoryPaging.h"
#import "TGStoriesViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Stories.h"
#import "TGClient+Notifications.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGTheme.h"
#import "RootViewController.h"
#import "TGStoryHelpers.h"
#import "TGStoryListScreen.h"
#import "TGTableRow.h"

@implementation TGStoryListViewController {
	NSMutableArray *_rows;
	NSMutableArray *_pinned;
	NSString *_nextOffset;
	NSInteger _fromStoryId;
	BOOL _loading;
	BOOL _loadFailed;
	BOOL _exhausted;
	NSUInteger _loadGeneration;
}

- (instancetype)init {
	__block __weak TGStoryListViewController *source = nil;
	self = [super initWithBuilder:^{ return TGStoryListScreenBuild(source); } style:TGStoryListScreenStyle()];
	if (!self)
		return nil;
	source = self;
	return self;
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

- (BOOL)isStoryList {
	return self.mode == TGStoryListArchive || self.mode == TGStoryListProfile ||
		self.mode == TGStoryListAlbum || self.mode == TGStoryListTag ||
		self.mode == TGStoryListVenue || self.mode == TGStoryListLocation;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	_rows = [[NSMutableArray alloc] init];
	_pinned = [[NSMutableArray alloc] init];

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
	[self refreshScreen];
	[self loadMore];
}

- (NSString *)pageTitle {
	return self.title;
}

- (BOOL)isAlbumsList {
	return self.mode == TGStoryListAlbums;
}

- (BOOL)canLoadMore {
	return !_exhausted;
}

- (void)showMessage:(NSString *)message {
	[[[TGAlertView alloc] initWithTitle:nil
								message:message
					  cancelButtonTitle:TGStr_Common_OK()
						  okButtonTitle:nil
						completionBlock:nil] show];
}

#pragma mark - loading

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
		[strongSelf refreshScreen];
	};
}

- (void)loadMore {
	if (_loading || _exhausted)
		return;
	_loading = YES;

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
									  [strongSelf refreshScreen];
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
		[strongSelf refreshScreen];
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
		[strongSelf refreshScreen];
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
		[strongSelf refreshScreen];
	}];
}

#pragma mark - table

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

- (NSString *)identifierForRowAtIndex:(NSInteger)index {
	return [NSString stringWithFormat:@"row.%ld", (long)index];
}

- (NSArray *)storyRows {
	NSMutableArray *rows = [[NSMutableArray alloc] initWithCapacity:_rows.count];
	for (NSUInteger index = 0; index < _rows.count; index++)
		[rows addObject:[self storyRowAtIndex:(NSInteger)index story:[_rows objectAtIndex:index]]];
	return rows;
}

- (TGTableRow *)storyRowAtIndex:(NSInteger)index story:(NSDictionary *)row {
	__weak TGStoryListViewController *weakSelf = self;
	NSString *identifier = [self identifierForRowAtIndex:index];
	dispatch_block_t tapped = ^{
		[weakSelf openRowAtIndex:index];
	};
	TGTableRow *tableRow = nil;
	if (self.mode == TGStoryListAlbums) {
		tableRow = [TGTableRow subtitleRowWithIdentifier:identifier title:TGStoryString(row, @"name") subtitle:@"" action:tapped];
		tableRow.disclosed = YES;
	} else if (self.mode == TGStoryListHidden || self.mode == TGStoryListExceptions) {
		NSString *name = TGStoryString(row, @"name");
		if (name.length == 0)
			name = TGStoryString(row, @"title");
		tableRow = [TGTableRow subtitleRowWithIdentifier:identifier title:name subtitle:@"" action:tapped];
	} else if (self.mode == TGStoryListForwards) {
		NSString *age = TGStoryAgeText((int)TGStoryNumber(row, @"date"));
		tableRow = [TGTableRow subtitleRowWithIdentifier:identifier title:[self forwardTitleForRow:row] subtitle:age action:tapped];
		tableRow.disclosed = TGStoryFlag(row, @"isStory");
	} else {
		NSString *age = TGStoryAgeText((int)TGStoryNumber(row, @"date"));
		BOOL isPinned = [_pinned containsObject:[NSNumber numberWithInteger:TGStoryNumber(row, @"id")]];
		NSString *subtitle = isPinned ? TGStr_Message_PinnedTextMessage(age) : age;
		tableRow = [TGTableRow subtitleRowWithIdentifier:identifier title:[self storySummary:row] subtitle:subtitle action:tapped];
	}
	if ([self isStoryList] || self.mode == TGStoryListAlbums) {
		tableRow = [tableRow longPressedWith:^{
			[weakSelf presentHeldActionsAtIndex:index];
		}];
	}
	return tableRow;
}

#pragma mark - selection

- (void)openRowAtIndex:(NSInteger)index {
	if (index >= (NSInteger)_rows.count)
		return;
	NSDictionary *row = [_rows objectAtIndex:(NSUInteger)index];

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
		[strongSelf refreshScreen];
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
							   [strongSelf refreshScreen];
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
	[self refreshScreen];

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
		[strongSelf refreshScreen];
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

- (void)presentHeldActionsAtIndex:(NSInteger)index {
	if (index < 0 || index >= (NSInteger)_rows.count)
		return;

	NSDictionary *row = [_rows objectAtIndex:(NSUInteger)index];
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
	[sheet tg_showFromRect:[self rectForRowWithIdentifier:[self identifierForRowAtIndex:index]] inView:self.tableView];
}

@end

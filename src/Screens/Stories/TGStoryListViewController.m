#import "TGStoryListViewController.h"
#import "TDError.h"
#import "TGIcons.h"
#import "TGStoryPaging.h"
#import "TGStoriesViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Stories.h"
#import "TGClient+Notifications.h"
#import "TGClient+TDSenders.h"
#import "TGStoryService.h"
#import "TGSettingsService.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGTheme.h"
#import "RootViewController.h"
#import "TGStoryHelpers.h"
#import "TGStoryListListBridge.h"
#import "TGStoryListRowModel.h"
#import "TGChatService.h"

typedef void (^TGStoryPageAppend)(NSArray *stories, BOOL more, TDError *error);

static TDError *TGStoryListMissingFailure(void) {
	return [[TDError alloc] initWithCode:400 message:TGStr_Stories_ListLoadFailed()];
}

@interface TGStoryListViewController () <TGStoryListListHandler>
@property (nonatomic, strong) TGStoryListListBridge *list;
@end

typedef NS_ENUM(NSInteger, TGStoryHeldAction) {
	TGStoryHeldActionPin,
	TGStoryHeldActionAlbum,
	TGStoryHeldActionUnprofile,
	TGStoryHeldActionProfile,
	TGStoryHeldActionUp,
	TGStoryHeldActionRemove,
	TGStoryHeldActionRename,
	TGStoryHeldActionAlbumUp,
	TGStoryHeldActionDeleteAlbum
};

@implementation TGStoryListViewController {
	NSMutableArray *_rows;
	NSMutableArray *_pinned;
	NSString *_nextOffset;
	NSInteger _fromStoryId;
	BOOL _loading;
	BOOL _loadFailed;
	BOOL _exhausted;
	NSUInteger _loadGeneration;
	void (^_firstLoadCompletion)(NSArray *, NSError *);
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

- (instancetype)init {
	TGStoryListListBridge *list = [[TGStoryListListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		_rows = [[NSMutableArray alloc] init];
		_pinned = [[NSMutableArray alloc] init];
		_locationState = @"";
		_locationCity = @"";
		_locationStreet = @"";
	}
	return self;
}

- (void)reload {
	__weak TGStoryListViewController *weakSelf = self;
	[self.list loadWithCompletion:^(__unused NSError *error) {
		[weakSelf refreshScreen];
	}];
}

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion {
	_firstLoadCompletion = [completion copy];
	_loadGeneration++;
	[_rows removeAllObjects];
	[_pinned removeAllObjects];
	_nextOffset = nil;
	_fromStoryId = 0;
	_loading = NO;
	_loadFailed = NO;
	_exhausted = NO;
	[self loadMore];
}

- (NSArray *)builtModels {
	NSMutableArray *models = [NSMutableArray arrayWithCapacity:_rows.count];
	for (NSUInteger index = 0; index < _rows.count; index++)
		[models addObject:[self rowModelForRow:[_rows objectAtIndex:index] index:(NSInteger)index]];
	return models;
}

- (TGStoryListRowModel *)rowModelForRow:(NSDictionary *)row index:(NSInteger)index {
	NSInteger storyId = TGStoryNumber(row, @"id");
	BOOL disclosure = NO;
	NSString *title = nil;
	NSString *detail = nil;
	if (self.mode == TGStoryListAlbums) {
		title = TGStoryString(row, @"name");
		detail = @"";
		disclosure = YES;
	} else if (self.mode == TGStoryListHidden || self.mode == TGStoryListExceptions) {
		title = TGStoryString(row, @"name");
		if (title.length == 0)
			title = TGStoryString(row, @"title");
		detail = @"";
	} else if (self.mode == TGStoryListForwards) {
		detail = TGStoryAgeText((int)TGStoryNumber(row, @"date"));
		title = [self forwardTitleForRow:row];
		disclosure = TGStoryFlag(row, @"isStory");
	} else {
		NSString *age = TGStoryAgeText((int)TGStoryNumber(row, @"date"));
		BOOL isPinned = [_pinned containsObject:[NSNumber numberWithInteger:storyId]];
		detail = isPinned ? TGStr_Message_PinnedTextMessage(age) : age;
		title = [self storySummary:row];
	}
	BOOL longPress = [self isStoryList] || self.mode == TGStoryListAlbums;
	return [TGStoryListRowModel modelWithIdentifier:[NSString stringWithFormat:@"row.%ld", (long)index]
		title:title
		detail:detail
		disclosureWithLongPress:(disclosure && longPress)
		disclosureOnly:(disclosure && !longPress)
		plainWithLongPress:(!disclosure && longPress)
		plainOnly:(!disclosure && !longPress)
		index:index
		storyId:storyId
		chatId:TGStoryChatId(row, @"chatId")];
}

- (void)refreshModels {
	self.list.models = [self builtModels];
	[self refreshScreen];
}

- (void)finishLoad {
	if (_firstLoadCompletion != nil) {
		void (^completion)(NSArray *, NSError *) = _firstLoadCompletion;
		_firstLoadCompletion = nil;
		completion([self builtModels], nil);
		return;
	}
	[self refreshModels];
}

- (NSString *)pageTitle {
	return self.title;
}

- (BOOL)isAlbumsList {
	return self.mode == TGStoryListAlbums;
}

- (BOOL)canLoadMore {
	return !_exhausted && !_loadFailed;
}

- (void)showMessage:(NSString *)message {
	[[[TGAlertView alloc] initWithTitle:nil
								message:message
					  cancelButtonTitle:TGStr_Common_OK()
						  okButtonTitle:nil
						completionBlock:nil] show];
}

#pragma mark - loading

- (TGStoryPageAppend)appendStoriesHandlerFailing:(NSString *)failure {
	NSUInteger generation = _loadGeneration;
	__weak TGStoryListViewController *weakSelf = self;
	return ^(NSArray *stories, BOOL more, TDError *error) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil || strongSelf->_loadGeneration != generation)
			return;
		strongSelf->_loading = NO;
		if (error != nil) {
			strongSelf->_loadFailed = YES;
			[strongSelf showMessage:failure];
			[strongSelf finishLoad];
			return;
		}
		if (stories.count > 0) {
			[strongSelf->_rows addObjectsFromArray:stories];
			NSDictionary *last = [stories objectAtIndex:stories.count - 1];
			strongSelf->_fromStoryId = TGStoryNumber(last, @"id");
		} else {
			more = NO;
		}
		strongSelf->_exhausted = !more;
		[strongSelf finishLoad];
	};
}

- (void)loadMore {
	if (_loading || _exhausted || _loadFailed)
		return;
	_loading = YES;

	TGStoryPageAppend appendStories = [self appendStoriesHandlerFailing:TGStr_Stories_ListLoadFailed()];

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
		[self loadForwardsPageAppending:appendStories];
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

- (void)loadArchivePageAppending:(TGStoryPageAppend)appendStories {
	__weak TGStoryListViewController *weakSelf = self;
	[TGStoryService archivedStoriesInChat:self.chatId
								 fromStoryId:_fromStoryId
									   limit:30
								  completion:^(NSArray *stories, NSInteger total, TDError *error) {
									  TGStoryListViewController *strongSelf = weakSelf;
									  if (strongSelf == nil)
										  return;
									  BOOL more = TGStoryPageHasMore(strongSelf->_rows.count, stories.count, total);
									  appendStories(stories, more, error);
								  }];
}

- (void)loadProfilePageAppending:(TGStoryPageAppend)appendStories {
	NSUInteger generation = _loadGeneration;
	__weak TGStoryListViewController *weakSelf = self;
	[TGStoryService profileStoriesInChat:self.chatId
								fromStoryId:_fromStoryId
									  limit:30
								 completion:^(NSArray *stories, NSArray *pinnedIds, NSInteger total, TDError *error) {
									 TGStoryListViewController *strongSelf = weakSelf;
									 if (strongSelf == nil || strongSelf->_loadGeneration != generation)
										 return;
									 if (error == nil) {
										 [strongSelf->_pinned removeAllObjects];
										 [strongSelf->_pinned addObjectsFromArray:pinnedIds];
									 }
									 BOOL more = TGStoryPageHasMore(strongSelf->_rows.count, stories.count, total);
									 appendStories(stories, more, error);
								 }];
}

- (void)loadAlbumPageAppending:(TGStoryPageAppend)appendStories {
	__weak TGStoryListViewController *weakSelf = self;
	NSInteger offset = (NSInteger)_rows.count;
	[TGStoryService storiesInAlbum:self.albumId
							   inChat:self.chatId
							   offset:offset
								limit:30
						   completion:^(NSArray *stories, NSInteger total, TDError *error) {
							   TGStoryListViewController *strongSelf = weakSelf;
							   if (strongSelf == nil)
								   return;
							   BOOL more = TGStoryPageHasMore(strongSelf->_rows.count, stories.count, total);
							   appendStories(stories, more, error);
						   }];
}

- (void)loadTagPageAppending:(TGStoryPageAppend)appendStories {
	if (self.tag.length == 0) {
		appendStories(@[], NO, TGStoryListMissingFailure());
		return;
	}
	__weak TGStoryListViewController *weakSelf = self;
	[TGStoryService searchStoriesWithTag:self.tag
							   posterChatId:0
									 offset:_nextOffset
									  limit:20
								 completion:^(NSArray *stories, NSString *nextOffset, NSInteger total, TDError *error) {
									 (void)total;
									 TGStoryListViewController *strongSelf = weakSelf;
									 if (strongSelf == nil)
										 return;
									 strongSelf->_nextOffset = nextOffset;
									 appendStories(stories, nextOffset.length > 0, error);
								 }];
}

- (void)loadVenuePageAppending:(TGStoryPageAppend)appendStories {
	if (self.venueProvider.length == 0 || self.venueId.length == 0) {
		appendStories(@[], NO, TGStoryListMissingFailure());
		return;
	}
	__weak TGStoryListViewController *weakSelf = self;
	[TGStoryService searchStoriesAtVenueProvider:self.venueProvider
											venueId:self.venueId
											 offset:_nextOffset
											  limit:20
										 completion:^(NSArray *stories, NSString *nextOffset, NSInteger total, TDError *error) {
											 (void)total;
											 TGStoryListViewController *strongSelf = weakSelf;
											 if (strongSelf == nil)
												 return;
											 strongSelf->_nextOffset = nextOffset;
											 appendStories(stories, nextOffset.length > 0, error);
										 }];
}

- (void)loadLocationPageAppending:(TGStoryPageAppend)appendStories {
	if (self.locationCountryCode.length == 0) {
		appendStories(@[], NO, TGStoryListMissingFailure());
		return;
	}
	__weak TGStoryListViewController *weakSelf = self;
	[TGStoryService searchStoriesAtCountryCode:self.locationCountryCode
											state:self.locationState
											 city:self.locationCity
										   street:self.locationStreet
										   offset:_nextOffset
											limit:20
									   completion:^(NSArray *stories, NSString *nextOffset, NSInteger total, TDError *error) {
										   (void)total;
										   TGStoryListViewController *strongSelf = weakSelf;
										   if (strongSelf == nil)
											   return;
										   strongSelf->_nextOffset = nextOffset;
										   appendStories(stories, nextOffset.length > 0, error);
									   }];
}

- (void)loadForwardsPageAppending:(TGStoryPageAppend)appendStories {
	__weak TGStoryListViewController *weakSelf = self;
	[TGStoryService publicForwardsOfStory:self.storyId
									  inChat:self.chatId
									  offset:_nextOffset
									   limit:20
								  completion:^(NSArray *forwards, NSString *nextOffset, TDError *error) {
									  TGStoryListViewController *strongSelf = weakSelf;
									  if (strongSelf == nil)
										  return;
									  strongSelf->_nextOffset = nextOffset;
									  appendStories(forwards, nextOffset.length > 0, error);
								  }];
}

- (void)loadAlbumList {
	TGStoryPageAppend appendAlbums = [self appendStoriesHandlerFailing:TGStr_Stories_AlbumsLoadFailed()];
	[TGStoryService storyAlbumsInChat:self.chatId completion:^(NSArray *albums, TDError *error) {
		appendAlbums(albums, NO, error);
	}];
}

- (void)loadHiddenPosters {
	TGStoryPageAppend appendUsers = [self appendStoriesHandlerFailing:TGStr_HiddenStories_LoadFailed()];
	[TGStoryService hiddenStoryPostersWithCompletion:^(NSArray *users, TDError *error) {
		appendUsers(users, NO, error);
	}];
}

- (void)loadNotificationExceptions {
	TGStoryPageAppend appendChats = [self appendStoriesHandlerFailing:TGStr_Notifications_ExceptionsLoadFailed()];
	[TGSettingsService storyNotificationExceptionsWithCompletion:^(NSArray *chats, TDError *error) {
		appendChats(chats, NO, error);
	}];
}

#pragma mark - table

- (NSString *)forwardTitleForRow:(NSDictionary *)row {
	NSString *title = TGStoryString(row, @"title");
	if (title.length > 0)
		return title;
	NSString *resolved = [TGChatService titleForChatId:TGStoryChatId(row, @"chatId")];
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
	return [NSString stringWithFormat:@"section1_row.%ld", (long)index];
}

#pragma mark - selection

- (void)selectModel:(TGStoryListRowModel *)model {
	[self openRowAtIndex:model.index];
}

- (void)longPressModel:(TGStoryListRowModel *)model {
	[self presentHeldActionsAtIndex:model.index];
}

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
		[self askMutingForChat:row anchor:[self rectForRowWithIdentifier:[self identifierForRowAtIndex:index]]];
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
					  [TGStoryService setStorySender:userId
												 isChat:isChat
										  storiesHidden:NO
											 completion:^(TDError *error) {
						  TGStoryListViewController *strongSelf = weakSelf;
						  if (!strongSelf)
							  return;
						  if (error != nil) {
							  [strongSelf showMessage:TGStr_Toast_CouldNotUnhideStories()];
							  return;
						  }
						  [strongSelf reload];
					  }];
				  }];
}

- (void)askMutingForChat:(NSDictionary *)chat anchor:(CGRect)anchor {
	int64_t chatId = TGStoryChatId(chat, @"id");
	if (chatId == 0)
		return;

	__weak TGStoryListViewController *weakSelf = self;
	TGActionSheetAction *muteAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_StoryFeed_ContextNotifyOff() action:nil];
	muteAction.handler = ^{
		[TGSettingsService setChat:chatId storiesMuted:YES];
		[weakSelf reload];
	};
	TGActionSheetAction *unmuteAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_StoryFeed_ContextNotifyOn() action:nil];
	unmuteAction.handler = ^{
		[TGSettingsService setChat:chatId storiesMuted:NO];
		[weakSelf reload];
	};
	NSArray *actions = [NSArray arrayWithObjects:muteAction, unmuteAction, nil];

	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:TGStoryString(chat, @"title")
						 actions:actions
					 actionBlock:nil
						  target:nil];
	[sheet tg_showFromRect:anchor inView:self.tableView];
}

- (void)createAlbumPressed {
	__weak TGStoryListViewController *weakSelf = self;
	TGAlertView *alert = nil;
	__block __weak TGAlertView *weakAlert = nil;
	void (^created)(TDStoryAlbum *, TDError *) = ^(__unused TDStoryAlbum *album, TDError *error) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (error != nil) {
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
		[TGStoryService createStoryAlbumWithChatId:strongSelf.chatId name:name storyIds:empty completion:created];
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
	void (^renamed)(TDStoryAlbum *, TDError *) = ^(__unused TDStoryAlbum *updated, TDError *error) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (error != nil) {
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
		[TGStoryService setStoryAlbumNameWithChatId:strongSelf.chatId storyAlbumId:albumId name:name completion:renamed];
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
							[TGStoryService deleteStoryAlbumWithChatId:chatId storyAlbumId:(int32_t)albumId completion:^(__unused TDOk *ok, TDError *error) {
								TGStoryListViewController *strongSelf = weakSelf;
								if (!strongSelf)
									return;
								if (error != nil)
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
	[TGStoryService reorderStoryAlbums:ids
								   inChat:self.chatId
							   completion:^(TDError *error) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[strongSelf showMessage:TGStr_Stories_CouldNotReorderTheAlbum()];
			[strongSelf reload];
			return;
		}
		[strongSelf->_rows removeAllObjects];
		[strongSelf->_rows addObjectsFromArray:ordered];
		[strongSelf refreshModels];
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
	[TGStoryService reorderStoryAlbumStoriesWithChatId:self.chatId
										  storyAlbumId:self.albumId
											  storyIds:ids
											completion:^(__unused TDStoryAlbum *album, TDError *error) {
							   TGStoryListViewController *strongSelf = weakSelf;
							   if (strongSelf == nil)
								   return;
							   if (error != nil) {
								   [strongSelf showMessage:TGStr_Stories_CouldNotReorderTheAlbum()];
								   [strongSelf reload];
								   return;
							   }
							   [strongSelf->_rows removeAllObjects];
							   [strongSelf->_rows addObjectsFromArray:ordered];
							   [strongSelf refreshModels];
						   }];
}

- (void)addStoryToAlbum:(NSInteger)storyId anchor:(CGRect)anchor {
	int64_t chatId = self.chatId;
	__weak TGStoryListViewController *weakSelf = self;
	[TGStoryService storyAlbumsInChat:chatId completion:^(NSArray *albums, TDError *error) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (error != nil) {
			[strongSelf showMessage:TGStr_Stories_AlbumsLoadFailed()];
			return;
		}
		if (albums.count == 0) {
			[strongSelf showMessage:TGStr_Stories_NoAlbumsYet()];
			return;
		}

		[strongSelf presentAlbumChooser:albums forStoryId:storyId inChat:chatId anchor:anchor];
	}];
}

- (void)presentAlbumChooser:(NSArray *)albums
				 forStoryId:(NSInteger)storyId
					 inChat:(int64_t)chatId
						 anchor:(CGRect)anchor {
	NSMutableArray *actions = [[NSMutableArray alloc] init];
	NSMutableDictionary *byTitle = [[NSMutableDictionary alloc] init];
	for (NSDictionary *album in albums) {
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
	void (^added)(TDStoryAlbum *, TDError *) = ^(__unused TDStoryAlbum *album, TDError *error) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		NSString *message = error == nil ? TGStr_Stories_ToastAddedToFolder(1) : TGStr_Stories_CouldNotAddToTheAlbum();
		[strongSelf showMessage:message];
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
		[TGStoryService addStoryAlbumStoriesWithChatId:chatId storyAlbumId:[albumId integerValue] storyIds:ids completion:added];
	};
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:TGStr_Stories_MenuAddToAlbum()
						 actions:actions
					 actionBlock:chosen
						  target:self];
	[sheet tg_showFromRect:anchor inView:self.tableView];
}

- (void)removeStoryFromAlbum:(NSInteger)storyId {
	__weak TGStoryListViewController *weakSelf = self;
	[TGStoryService removeStoryAlbumStoriesWithChatId:self.chatId
									 storyAlbumId:self.albumId
										 storyIds:[NSArray arrayWithObject:[NSNumber numberWithInteger:storyId]]
									   completion:^(__unused TDStoryAlbum *album, TDError *error) {
							  TGStoryListViewController *strongSelf = weakSelf;
							  if (strongSelf == nil)
								  return;
							  if (error != nil) {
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

	__weak TGStoryListViewController *weakSelf = self;
	[TGStoryService setPinnedStories:ids
		inChat:self.chatId
		completion:^(TDError *error) {
		TGStoryListViewController *strongSelf = weakSelf;
		if (error != nil) {
			[strongSelf showMessage:TGStr_Stories_CouldNotPinTheStory()];
			return;
		}
		if (!strongSelf)
			return;
		[strongSelf->_pinned removeAllObjects];
		[strongSelf->_pinned addObjectsFromArray:ids];
		[strongSelf refreshModels];
	}];
}

#pragma mark - long press

- (TGActionSheetAction *)heldActionWithTitle:(NSString *)title kind:(TGStoryHeldAction)kind row:(NSDictionary *)row index:(NSInteger)index type:(TGActionSheetActionType)type {
	__weak TGStoryListViewController *weakSelf = self;
	TGActionSheetAction *action = [[TGActionSheetAction alloc] initWithTitle:title action:nil type:type];
	action.handler = ^{
		[weakSelf performHeldAction:kind row:row index:index];
	};
	return action;
}

- (NSMutableArray *)heldRowActionsForStory:(NSDictionary *)row index:(NSInteger)index {
	NSMutableArray *actions = [[NSMutableArray alloc] init];
	NSInteger storyId = TGStoryNumber(row, @"id");
	BOOL canAddToAlbum = TGStoryFlag(row, @"canAddToAlbum");

	if (self.mode == TGStoryListProfile) {
		BOOL isPinned = [_pinned containsObject:[NSNumber numberWithInteger:storyId]];
		NSString *pinTitle = isPinned ? TGStr_ChatList_Context_Unpin() : TGStr_StoryList_ItemAction_Pin();
		[actions addObject:[self heldActionWithTitle:pinTitle kind:TGStoryHeldActionPin row:row index:index type:TGActionSheetActionTypeGeneric]];
		if (canAddToAlbum)
			[actions addObject:[self heldActionWithTitle:TGStr_Stories_MenuAddToAlbum() kind:TGStoryHeldActionAlbum row:row index:index type:TGActionSheetActionTypeGeneric]];
		[actions addObject:[self heldActionWithTitle:TGStr_Story_Context_RemoveFromProfile() kind:TGStoryHeldActionUnprofile row:row index:index type:TGActionSheetActionTypeDestructive]];
	} else if (self.mode == TGStoryListArchive) {
		[actions addObject:[self heldActionWithTitle:TGStr_StoryList_SaveToProfile() kind:TGStoryHeldActionProfile row:row index:index type:TGActionSheetActionTypeGeneric]];
		if (canAddToAlbum)
			[actions addObject:[self heldActionWithTitle:TGStr_Stories_MenuAddToAlbum() kind:TGStoryHeldActionAlbum row:row index:index type:TGActionSheetActionTypeGeneric]];
	} else if (self.mode == TGStoryListAlbum) {
		[actions addObject:[self heldActionWithTitle:TGStr_Conversation_MessageOptionsLinkMoveUp() kind:TGStoryHeldActionUp row:row index:index type:TGActionSheetActionTypeGeneric]];
		[actions addObject:[self heldActionWithTitle:TGStr_Stories_MenuRemoveFromAlbum() kind:TGStoryHeldActionRemove row:row index:index type:TGActionSheetActionTypeDestructive]];
	} else if (self.mode == TGStoryListAlbums) {
		[actions addObject:[self heldActionWithTitle:TGStr_PeerInfo_Gifts_RenameCollection() kind:TGStoryHeldActionRename row:row index:index type:TGActionSheetActionTypeGeneric]];
		[actions addObject:[self heldActionWithTitle:TGStr_Conversation_MessageOptionsLinkMoveUp() kind:TGStoryHeldActionAlbumUp row:row index:index type:TGActionSheetActionTypeGeneric]];
		[actions addObject:[self heldActionWithTitle:TGStr_Stories_MenuDeleteAlbum() kind:TGStoryHeldActionDeleteAlbum row:row index:index type:TGActionSheetActionTypeDestructive]];
	}

	return actions;
}

- (void)performHeldAction:(TGStoryHeldAction)action row:(NSDictionary *)row index:(NSInteger)index {
	__weak TGStoryListViewController *weakSelf = self;
	NSInteger storyId = TGStoryNumber(row, @"id");
	switch (action) {
		case TGStoryHeldActionPin:
			[self togglePinnedForStory:storyId];
			break;
		case TGStoryHeldActionAlbum:
			[self addStoryToAlbum:storyId anchor:[self rectForRowWithIdentifier:[self identifierForRowAtIndex:index]]];
			break;
		case TGStoryHeldActionUnprofile:
			[TGStoryService setStoryIsPostedToChatPageWithStoryPosterChatId:self.chatId storyId:(int32_t)storyId isPostedToChatPage:NO completion:^(__unused TDOk *ok, TDError *error) {
				TGStoryListViewController *innerSelf = weakSelf;
				if (!innerSelf)
					return;
				if (error != nil) {
					[innerSelf showMessage:TGStr_Toast_CouldNotRemoveStoryFromProfile()];
					return;
				}
				[innerSelf reload];
			}];
			break;
		case TGStoryHeldActionProfile:
			[TGStoryService setStoryIsPostedToChatPageWithStoryPosterChatId:self.chatId storyId:(int32_t)storyId isPostedToChatPage:YES completion:^(__unused TDOk *ok, TDError *error) {
				TGStoryListViewController *innerSelf = weakSelf;
				if (!innerSelf)
					return;
				if (error != nil) {
					[innerSelf showMessage:TGStr_Toast_CouldNotSaveStoryToProfile()];
					return;
				}
				[innerSelf showMessage:TGStr_Story_ToastSavedToProfileTitle()];
			}];
			break;
		case TGStoryHeldActionUp:
			[self moveStoryUp:index];
			break;
		case TGStoryHeldActionRemove:
			[self removeStoryFromAlbum:storyId];
			break;
		case TGStoryHeldActionRename:
			[self renameAlbum:row];
			break;
		case TGStoryHeldActionAlbumUp:
			[self moveAlbumUp:index];
			break;
		case TGStoryHeldActionDeleteAlbum:
			[self deleteAlbum:row];
			break;
	}
}

- (void)presentHeldActionsAtIndex:(NSInteger)index {
	if (index < 0 || index >= (NSInteger)_rows.count)
		return;

	NSDictionary *row = [_rows objectAtIndex:(NSUInteger)index];
	NSArray *actions = [self heldRowActionsForStory:row index:index];

	if (actions.count == 0)
		return;

	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:nil
						 actions:actions
					 actionBlock:nil
						  target:nil];
	[sheet tg_showFromRect:[self rectForRowWithIdentifier:[self identifierForRowAtIndex:index]] inView:self.tableView];
}

@end

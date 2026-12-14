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
#import "TGStoryAlbum.h"
#import "TGStoryRow.h"
#import "TGStoryForward.h"
#import "TGStoryHiddenPoster.h"
#import "TGChatService.h"

typedef void (^TGStoryPageAppend)(NSArray *stories, BOOL more, TDError *error);

static TDError *TGStoryListMissingFailure(void) {
	return [[TDError alloc] initWithCode:400 message:TGStr_Stories_ListLoadFailed()];
}

@interface TGStoryListViewController () <TGStoryListListHandler>
@property (nonatomic, strong) TGStoryListListBridge *list;
@end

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
	for (NSUInteger index = 0; index < _rows.count; index++) {
		id row = [_rows objectAtIndex:index];
		NSInteger position = (NSInteger)index;
		TGStoryListRowModel *model = nil;
		if (self.mode == TGStoryListAlbums)
			model = [self albumRowModelForAlbum:row index:position];
		else if ([self isStoryList])
			model = [self storyRowModelForRow:row index:position];
		else if (self.mode == TGStoryListForwards)
			model = [self forwardRowModelForForward:row index:position];
		else if (self.mode == TGStoryListHidden)
			model = [self hiddenRowModelForPoster:row index:position];
		else
			model = [self rowModelForRow:row index:position];
		[models addObject:model];
	}
	return models;
}

- (TGStoryListRowModel *)storyRowModelForRow:(TGStoryRow *)row index:(NSInteger)index {
	NSString *age = TGStoryAgeText((int)row.date);
	BOOL isPinned = [_pinned containsObject:[NSNumber numberWithInteger:(NSInteger)row.storyId]];
	NSString *detail = isPinned ? TGStr_Message_PinnedTextMessage(age) : age;
	return [TGStoryListRowModel modelWithIdentifier:[NSString stringWithFormat:@"row.%ld", (long)index]
		title:[self storySummary:row]
		detail:detail
		disclosureWithLongPress:NO
		disclosureOnly:NO
		plainWithLongPress:YES
		plainOnly:NO
		index:index
		storyId:(NSInteger)row.storyId
		chatId:row.chatId];
}

- (TGStoryListRowModel *)albumRowModelForAlbum:(TGStoryAlbum *)album index:(NSInteger)index {
	return [TGStoryListRowModel modelWithIdentifier:[NSString stringWithFormat:@"row.%ld", (long)index]
		title:album.name
		detail:@""
		disclosureWithLongPress:YES
		disclosureOnly:NO
		plainWithLongPress:NO
		plainOnly:NO
		index:index
		storyId:(NSInteger)album.albumId
		chatId:0];
}

- (TGStoryListRowModel *)forwardRowModelForForward:(TGStoryForward *)forward index:(NSInteger)index {
	BOOL disclosure = forward.isStory;
	return [TGStoryListRowModel modelWithIdentifier:[NSString stringWithFormat:@"row.%ld", (long)index]
		title:[self forwardTitleForForward:forward]
		detail:TGStoryAgeText((int)forward.date)
		disclosureWithLongPress:NO
		disclosureOnly:disclosure
		plainWithLongPress:NO
		plainOnly:!disclosure
		index:index
		storyId:(NSInteger)forward.storyId
		chatId:forward.chatId];
}

- (TGStoryListRowModel *)hiddenRowModelForPoster:(TGStoryHiddenPoster *)poster index:(NSInteger)index {
	return [TGStoryListRowModel modelWithIdentifier:[NSString stringWithFormat:@"row.%ld", (long)index]
		title:poster.name
		detail:@""
		disclosureWithLongPress:NO
		disclosureOnly:NO
		plainWithLongPress:NO
		plainOnly:YES
		index:index
		storyId:(NSInteger)poster.senderId
		chatId:0];
}

- (TGStoryListRowModel *)rowModelForRow:(NSDictionary *)row index:(NSInteger)index {
	NSString *title = TGStoryString(row, @"name");
	if (title.length == 0)
		title = TGStoryString(row, @"title");
	return [TGStoryListRowModel modelWithIdentifier:[NSString stringWithFormat:@"row.%ld", (long)index]
		title:title
		detail:@""
		disclosureWithLongPress:NO
		disclosureOnly:NO
		plainWithLongPress:NO
		plainOnly:YES
		index:index
		storyId:TGStoryNumber(row, @"id")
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
			if ([strongSelf isStoryList]) {
				TGStoryRow *last = stories.lastObject;
				strongSelf->_fromStoryId = (NSInteger)last.storyId;
			}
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

- (NSString *)forwardTitleForForward:(TGStoryForward *)forward {
	NSString *resolved = [TGChatService titleForChatId:forward.chatId];
	return resolved.length > 0 ? resolved : TGStr_Contacts_UnknownName();
}

- (NSString *)storySummary:(TGStoryRow *)story {
	if (story.caption.length > 0)
		return story.caption;
	if (story.contentKind == TDStoryContentKindStoryContentVideo)
		return TGStr_Message_Video();
	if (story.contentKind == TDStoryContentKindStoryContentLive)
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

	if (self.mode == TGStoryListAlbums) {
		TGStoryAlbum *album = [_rows objectAtIndex:(NSUInteger)index];
		TGStoryListViewController *list = [[TGStoryListViewController alloc] init];
		list.mode = TGStoryListAlbum;
		list.chatId = self.chatId;
		list.albumId = (NSInteger)album.albumId;
		list.title = album.name;
		[self.navigationController pushViewController:list animated:YES];
		return;
	}

	if ([self isStoryList]) {
		TGStoryRow *story = [_rows objectAtIndex:(NSUInteger)index];
		[self openStory:(NSInteger)story.storyId
				 inChat:(story.chatId != 0 ? story.chatId : self.chatId)
				   name:self.title];
		return;
	}

	if (self.mode == TGStoryListForwards) {
		TGStoryForward *forward = [_rows objectAtIndex:(NSUInteger)index];
		if (!forward.isStory)
			return;
		[self openStory:(NSInteger)forward.storyId
				 inChat:forward.chatId
				   name:[self forwardTitleForForward:forward]];
		return;
	}

	if (self.mode == TGStoryListHidden) {
		[self unhidePoster:[_rows objectAtIndex:(NSUInteger)index]];
		return;
	}

	NSDictionary *row = [_rows objectAtIndex:(NSUInteger)index];

	if (self.mode == TGStoryListExceptions) {
		[self askMutingForChat:row anchor:[self rectForRowWithIdentifier:[self identifierForRowAtIndex:index]]];
		return;
	}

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

- (void)unhidePoster:(TGStoryHiddenPoster *)user {
	int64_t userId = user.senderId;
	if (userId == 0)
		return;
	BOOL isChat = user.isChat;
	NSString *name = user.name;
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

	NSArray *actions = [NSArray arrayWithObjects:
			[[TGActionSheetAction alloc] initWithTitle:TGStr_StoryFeed_ContextNotifyOff() action:@"mute"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_StoryFeed_ContextNotifyOn() action:@"unmute"], nil];

	__weak TGStoryListViewController *weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:TGStoryString(chat, @"title")
						 actions:actions
					 actionBlock:^(id target, NSString *action) {
						 (void)target;
						 [TGSettingsService setChat:chatId storiesMuted:[action isEqualToString:@"mute"]];
						 [weakSelf reload];
					 }
						  target:self];
	[sheet tg_showFromRect:anchor inView:self.tableView];
}

#pragma mark - albums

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

- (void)renameAlbum:(TGStoryAlbum *)album {
	NSInteger albumId = (NSInteger)album.albumId;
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
		[alert textFieldAtIndex:0].text = album.name;
	}
	[alert show];
}

- (void)deleteAlbum:(TGStoryAlbum *)album {
	NSInteger albumId = (NSInteger)album.albumId;
	int64_t chatId = self.chatId;
	__weak TGStoryListViewController *weakSelf = self;
	[[[TGAlertView alloc] initWithTitle:nil
								message:TGStr_Stories_DeleteAlbum_Confirmation(album.name)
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
	for (TGStoryAlbum *entry in ordered)
		[ids addObject:[NSNumber numberWithInteger:(NSInteger)entry.albumId]];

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
	for (TGStoryRow *entry in ordered)
		[ids addObject:[NSNumber numberWithInteger:(NSInteger)entry.storyId]];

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
	for (TGStoryAlbum *album in albums) {
		NSString *name = album.name;
		if (name.length == 0)
			continue;
		[byTitle setObject:[NSNumber numberWithInteger:(NSInteger)album.albumId] forKey:name];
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

- (NSMutableArray *)heldRowActionsForStory:(TGStoryRow *)row {
	NSMutableArray *actions = [[NSMutableArray alloc] init];
	NSInteger storyId = (NSInteger)row.storyId;
	BOOL canAddToAlbum = row.canAddToAlbum;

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
	}

	return actions;
}

- (NSMutableArray *)heldRowActionsForAlbum {
	NSMutableArray *actions = [[NSMutableArray alloc] init];
	TGActionSheetAction *sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_PeerInfo_Gifts_RenameCollection() action:@"rename"];
	[actions addObject:sheetAction];
	sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Conversation_MessageOptionsLinkMoveUp() action:@"albumup"];
	[actions addObject:sheetAction];
	sheetAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Stories_MenuDeleteAlbum() action:@"deletealbum" type:TGActionSheetActionTypeDestructive];
	[actions addObject:sheetAction];
	return actions;
}

- (void)presentHeldActionsAtIndex:(NSInteger)index {
	if (index < 0 || index >= (NSInteger)_rows.count)
		return;

	if (self.mode == TGStoryListAlbums) {
		[self presentHeldAlbumActionsAtIndex:index];
		return;
	}

	if (![self isStoryList])
		return;

	TGStoryRow *row = [_rows objectAtIndex:(NSUInteger)index];
	NSInteger storyId = (NSInteger)row.storyId;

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
							 [strongSelf addStoryToAlbum:storyId anchor:[strongSelf rectForRowWithIdentifier:[strongSelf identifierForRowAtIndex:index]]];
						 else if ([action isEqualToString:@"unprofile"]) {
							 [TGStoryService setStoryIsPostedToChatPageWithStoryPosterChatId:strongSelf.chatId storyId:(int32_t)storyId isPostedToChatPage:NO completion:^(__unused TDOk *ok, TDError *error) {
								 TGStoryListViewController *innerSelf = weakSelf;
								 if (!innerSelf)
									 return;
								 if (error != nil) {
									 [innerSelf showMessage:TGStr_Toast_CouldNotRemoveStoryFromProfile()];
									 return;
								 }
								 [innerSelf reload];
							 }];
						 } else if ([action isEqualToString:@"profile"]) {
							 [TGStoryService setStoryIsPostedToChatPageWithStoryPosterChatId:strongSelf.chatId storyId:(int32_t)storyId isPostedToChatPage:YES completion:^(__unused TDOk *ok, TDError *error) {
								 TGStoryListViewController *innerSelf = weakSelf;
								 if (!innerSelf)
									 return;
								 if (error != nil) {
									 [innerSelf showMessage:TGStr_Toast_CouldNotSaveStoryToProfile()];
									 return;
								 }
								 [innerSelf showMessage:TGStr_Story_ToastSavedToProfileTitle()];
							 }];
						 } else if ([action isEqualToString:@"up"])
							 [strongSelf moveStoryUp:index];
						 else if ([action isEqualToString:@"remove"])
							 [strongSelf removeStoryFromAlbum:storyId];
					 }
						  target:self];
	[sheet tg_showFromRect:[self rectForRowWithIdentifier:[self identifierForRowAtIndex:index]] inView:self.tableView];
}

- (void)presentHeldAlbumActionsAtIndex:(NSInteger)index {
	TGStoryAlbum *album = [_rows objectAtIndex:(NSUInteger)index];
	NSArray *actions = [self heldRowActionsForAlbum];

	__weak TGStoryListViewController *weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:nil
						 actions:actions
					 actionBlock:^(id target, NSString *action) {
						 (void)target;
						 TGStoryListViewController *strongSelf = weakSelf;
						 if (strongSelf == nil)
							 return;

						 if ([action isEqualToString:@"rename"])
							 [strongSelf renameAlbum:album];
						 else if ([action isEqualToString:@"albumup"])
							 [strongSelf moveAlbumUp:(NSUInteger)index];
						 else if ([action isEqualToString:@"deletealbum"])
							 [strongSelf deleteAlbum:album];
					 }
						  target:self];
	[sheet tg_showFromRect:[self rectForRowWithIdentifier:[self identifierForRowAtIndex:index]] inView:self.tableView];
}

@end

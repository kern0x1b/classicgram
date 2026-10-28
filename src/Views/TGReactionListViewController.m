#import "TDError.h"
#import "TGClient+Contacts.h"
#import "TGReactionListViewController.h"
#import "TGReactionListScreen.h"
#import "TGReactionRowData.h"
#import "TGReactionPickerViewInternal.h"
#import "TGReactionService.h"
#import "TGFileDownloadService.h"
#import "TGUserDisplayNameStore.h"
#import "TGSettingsService.h"
#import "TGProfileService.h"
#import "TGClient.h"
#import "TGTableRow.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGActionSheet.h"
#import "TGSnackbar.h"

@interface TGReactionListViewController () <TGReactionListScreenSource> {
	int64_t _chatId;
	int64_t _messageId;
	NSArray *_filters;
	NSMutableArray *_rows;
	NSMutableDictionary *_photos;
	NSMutableSet *_photosRequested;
	NSString *_nextOffset;
	NSInteger _totalCount;
	NSInteger _selectedFilter;
	NSInteger _generation;
	BOOL _loading;
	BOOL _exhausted;
	BOOL _canDelete;
	BOOL _canReport;
	int64_t _actionSenderId;
	NSString *_actionName;
	id _customEmojiObserverToken;
}

@end

@implementation TGReactionListViewController

- (id)initWithMessage:(int64_t)messageId chatId:(int64_t)chatId chips:(NSArray *)chips {
	__block __weak TGReactionListViewController *source = nil;
	self = [super initWithBuilder:^{ return TGReactionListScreenBuild(source); } style:TGReactionListScreenStyle()];
	if (self == nil)
		return nil;
	source = self;

	_messageId = messageId;
	_chatId = chatId;
	_rows = [[NSMutableArray alloc] init];
	_photos = [[NSMutableDictionary alloc] init];
	_photosRequested = [[NSMutableSet alloc] init];
	_nextOffset = nil;
	_selectedFilter = 0;

	NSMutableArray *filters = [[NSMutableArray alloc] init];
	[filters addObject:@""];
	for (id raw in chips) {
		if (![raw isKindOfClass:[NSDictionary class]])
			continue;
		if ([[(NSDictionary *)raw objectForKey:@"custom"] boolValue])
			continue;
		NSString *emoji = [(NSDictionary *)raw objectForKey:@"emoji"];
		if ([emoji isKindOfClass:[NSString class]] && emoji.length > 0 &&
			![filters containsObject:emoji])
			[filters addObject:emoji];
	}
	_filters = filters;

	return self;
}

- (void)dealloc {
	[NSObject cancelPreviousPerformRequestsWithTarget:self];
	if (_customEmojiObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_customEmojiObserverToken];
}

- (void)viewDidLoad {
	[super viewDidLoad];

	__weak typeof(self) weakSelf = self;
	_customEmojiObserverToken = [TGReactionService addCustomEmojiResolvedObserver:^{
		TGReactionListViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		[strongSelf customEmojiResolved];
	}];

	[self loadPermissions];
	[self reload];
}

- (void)close {
	if ([self respondsToSelector:@selector(dismissViewControllerAnimated:completion:)])
		[self dismissViewControllerAnimated:YES completion:nil];
	else
		[self dismissModalViewControllerAnimated:YES];
}

#pragma mark filters

- (NSString *)currentFilter {
	if (_selectedFilter <= 0 || _selectedFilter >= (NSInteger)_filters.count)
		return nil;
	NSString *emoji = [_filters objectAtIndex:(NSUInteger)_selectedFilter];
	return emoji.length > 0 ? emoji : nil;
}

- (NSArray *)filterTitles {
	if (_filters.count <= 2)
		return @[];
	NSMutableArray *titles = [[NSMutableArray alloc] init];
	for (NSString *value in _filters)
		[titles addObject:(value.length > 0 ? value : TGStr_ChatList_Tabs_All())];
	return titles;
}

- (NSInteger)selectedFilterIndex {
	return _selectedFilter;
}

- (void)selectFilter:(NSInteger)index {
	if (index == _selectedFilter || index < 0 || index >= (NSInteger)_filters.count)
		return;
	_selectedFilter = index;
	[self reload];
}

#pragma mark loading

- (void)loadPermissions {
	__weak TGReactionListViewController *weakSelf = self;
	void (^apply)(BOOL, BOOL) = ^(BOOL canDelete, BOOL canReport) {
		TGReactionListViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf->_canDelete = canDelete;
		strongSelf->_canReport = canReport;
	};
	[TGReactionService reactionPermissionsForMessage:_messageId inChat:_chatId completion:apply];
}

- (void)reload {
	_generation++;
	_loading = NO;
	[_rows removeAllObjects];
	_nextOffset = nil;
	_exhausted = NO;
	_totalCount = 0;
	[self refreshScreen];
	[self loadMore];
}

- (void)customEmojiResolved {
	NSArray *resolved = [TGReactionService resolvedReactorRows:_rows];
	if (resolved == _rows)
		return;
	[_rows setArray:resolved];
	[self refreshScreen];
}

- (void)loadMore {
	if (_loading || _exhausted)
		return;
	_loading = YES;
	if (_rows.count == 0)
		[self refreshScreen];

	NSInteger generation = _generation;
	__weak TGReactionListViewController *weakSelf = self;
	[TGReactionService addedReactionsForMessage:_messageId
										 inChat:_chatId
										  emoji:[self currentFilter]
										 offset:_nextOffset
										  limit:kListPageSize
									 completion:^(NSArray *reactors,
										 NSString *nextOffset,
										 NSInteger totalCount) {
										 TGReactionListViewController *strongSelf = weakSelf;
										 if (strongSelf == nil || strongSelf->_generation != generation)
											 return;

										 strongSelf->_loading = NO;
										 for (id raw in reactors) {
											 if ([raw isKindOfClass:[NSDictionary class]])
												 [strongSelf->_rows addObject:raw];
										 }
										 if (totalCount > 0)
											 strongSelf->_totalCount = totalCount;

										 strongSelf->_nextOffset = [nextOffset isKindOfClass:[NSString class]] ? nextOffset : nil;
										 if (strongSelf->_nextOffset.length == 0 || reactors.count == 0)
											 strongSelf->_exhausted = YES;

										 [strongSelf refreshScreen];
										 [strongSelf fetchPhotos];
									 }];
}

- (void)fetchPhotos {
	__weak TGReactionListViewController *weakSelf = self;
	for (NSDictionary *row in [_rows copy]) {
		int64_t senderId = [[row objectForKey:@"senderId"] longLongValue];
		if (senderId == 0)
			continue;
		NSNumber *key = [NSNumber numberWithLongLong:senderId];
		if ([_photos objectForKey:key] != nil || [_photosRequested containsObject:key])
			continue;

		NSNumber *fileId = senderId > 0
			? [TGSettingsService photoFileIdForUserId:senderId]
			: [TGProfileService photoFileIdForChat:senderId];
		if (![fileId isKindOfClass:[NSNumber class]])
			continue;
		[_photosRequested addObject:key];

		[TGFileDownloadService downloadFile:[fileId longLongValue] completion:^(NSString *path) {
			if (path.length == 0) {
				TGReactionListViewController *strongSelf = weakSelf;
				if (strongSelf != nil)
					[strongSelf->_photosRequested removeObject:key];
				return;
			}
			dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_LOW, 0), ^{
				UIImage *thumb = TGDecodeSquareThumbnail(path, kListAvatarSide);
				dispatch_async(dispatch_get_main_queue(), ^{
					TGReactionListViewController *strongSelf = weakSelf;
					if (strongSelf == nil || thumb == nil)
						return;
					[strongSelf->_photos setObject:thumb forKey:key];
					[strongSelf reloadSoon];
				});
			});
		}];
	}
}

- (void)reloadSoon {
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(reloadNow)
											   object:nil];
	[self performSelector:@selector(reloadNow) withObject:nil afterDelay:0.15f];
}

- (void)reloadNow {
	[self refreshScreen];
}

#pragma mark screen source

- (NSString *)reactorsTitle {
	NSInteger shown = _totalCount > 0 ? _totalCount : (NSInteger)_rows.count;
	return shown > 0
		? TGStr_Chat_ContextReactionCount(shown)
		: TGStr_PeerInfo_AllowedReactions_Title();
}

- (BOOL)isLoading {
	return _loading && _rows.count == 0;
}

- (BOOL)hasMoreRows {
	return !_exhausted;
}

- (void)loadMoreRows {
	[self loadMore];
}

- (NSString *)nameForRow:(NSDictionary *)row {
	NSString *name = [row objectForKey:@"name"];
	if ([name isKindOfClass:[NSString class]] && name.length > 0)
		return name;

	int64_t senderId = [[row objectForKey:@"senderId"] longLongValue];
	if (senderId > 0) {
		NSString *known = [TGUserDisplayNameStore nameForUserId:senderId];
		if (known.length > 0)
			return known;
	}
	return TGStr_Reactions_UnknownReactor();
}

- (NSArray *)reactorRows {
	NSMutableArray *rows = [[NSMutableArray alloc] init];
	__weak TGReactionListViewController *weakSelf = self;
	for (NSUInteger index = 0; index < _rows.count; index++) {
		NSDictionary *raw = [_rows objectAtIndex:index];
		int64_t senderId = [[raw objectForKey:@"senderId"] longLongValue];
		NSString *name = [self nameForRow:raw];
		NSString *emoji = [raw objectForKey:@"emoji"];

		TGReactionRowData *data = [[TGReactionRowData alloc] init];
		data.name = name;
		data.emoji = [emoji isKindOfClass:[NSString class]] ? emoji : @"";
		data.senderId = senderId;
		data.photo = [_photos objectForKey:[NSNumber numberWithLongLong:senderId]];

		NSString *identifier = [NSString stringWithFormat:@"reactor.%lu", (unsigned long)index];
		TGTableRow *row = [TGTableRow componentRowWithIdentifier:identifier
														  height:(NSInteger)kListRowHeight
															data:data];
		if (senderId != 0) {
			row.action = ^{
				TGReactionListViewController *strongSelf = weakSelf;
				[strongSelf openProfileForSender:senderId name:name];
			};
			row.longPressAction = ^{
				TGReactionListViewController *strongSelf = weakSelf;
				[strongSelf showModerationForSender:senderId name:name];
			};
		}
		[rows addObject:row];
	}
	return rows;
}

- (void)openProfileForSender:(int64_t)senderId name:(NSString *)name {
	if (!self.onOpenProfile || senderId == 0)
		return;
	UINavigationController *nav = self.navigationController;

	if (senderId < 0) {
		self.onOpenProfile(senderId, 0, name, nav);
		return;
	}

	TGReactionOpenProfileBlock onOpenProfile = self.onOpenProfile;
	[[TGClient shared] privateChatWithUser:senderId completion:^(int64_t chatId, TDError *error) {
		onOpenProfile(chatId, senderId, name, nav);
	}];
}

- (void)showModerationForSender:(int64_t)senderId name:(NSString *)name {
	if (!_canDelete && !_canReport)
		return;

	_actionSenderId = senderId;
	_actionName = name;

	NSMutableArray *actions = [[NSMutableArray alloc] init];
	if (_canDelete) {
		[actions addObject:[[TGActionSheetAction alloc]
							   initWithTitle:TGStr_Chat_AdminActionSheet_DeleteAllReactions()
									  action:@"delete"
										type:TGActionSheetActionTypeDestructive]];
		[actions addObject:[[TGActionSheetAction alloc]
							   initWithTitle:TGStr_Chat_AdminActionSheet_DeleteAllSingle(_actionName)
									  action:@"deleteAll"
										type:TGActionSheetActionTypeDestructive]];
	}
	if (_canReport) {
		[actions addObject:[[TGActionSheetAction alloc]
							   initWithTitle:TGStr_ReportPeer_Report()
									  action:@"report"]];
	}
	[actions addObject:[[TGActionSheetAction alloc]
						   initWithTitle:TGStr_Common_Cancel()
								  action:@"cancel"
									type:TGActionSheetActionTypeCancel]];

	__weak TGReactionListViewController *weakSelf = self;
	void (^handler)(id, NSString *) = ^(id target, NSString *action) {
		TGReactionListViewController *strongSelf = weakSelf;
		if (strongSelf != nil)
			[strongSelf performModerationAction:action];
	};
	TGActionSheet *sheet = [[TGActionSheet alloc]
		initWithTitle:_actionName
			  actions:actions
		  actionBlock:handler
			   target:self];
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.tableView.bounds), CGRectGetMidY(self.tableView.bounds), 1, 1)
					inView:self.tableView];
}

- (void)performModerationAction:(NSString *)action {
	int64_t senderId = _actionSenderId;
	if (senderId == 0)
		return;

	__weak typeof(self) weakSelf = self;
	void (^onModerationResult)(BOOL) = ^(BOOL ok) {
		TGReactionListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!ok) {
			[strongSelf reload];
			[TGSnackbar showInView:strongSelf.view
							   text:TGStr_Toast_CouldNotModerateReactions()
							seconds:2
						   onCommit:nil];
			return;
		}
		[strongSelf removeRowsFromSender:senderId];
	};

	if ([action isEqualToString:@"delete"]) {
		[TGReactionService deleteReactionsFromSender:senderId
										   onMessage:_messageId
											  inChat:_chatId
										  completion:onModerationResult];
	} else if ([action isEqualToString:@"deleteAll"]) {
		[TGReactionService deleteAllRecentReactionsFromSender:senderId
														inChat:_chatId
													completion:onModerationResult];
	} else if ([action isEqualToString:@"report"]) {
		[TGReactionService reportReactionsFromSender:senderId
										   onMessage:_messageId
											  inChat:_chatId
										  completion:onModerationResult];
	}
}

- (void)removeRowsFromSender:(int64_t)senderId {
	NSMutableArray *kept = [[NSMutableArray alloc] init];
	for (NSDictionary *row in _rows) {
		if ([[row objectForKey:@"senderId"] longLongValue] != senderId)
			[kept addObject:row];
	}
	NSInteger removed = (NSInteger)_rows.count - (NSInteger)kept.count;
	[_rows setArray:kept];
	if (_totalCount >= removed)
		_totalCount -= removed;
	[self refreshScreen];
}

@end

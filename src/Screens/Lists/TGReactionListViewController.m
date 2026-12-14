#import "TDError.h"
#import "TGReactionChips.h"
#import "TGClient+Contacts.h"
#import "TGReactionListViewController.h"
#import "TGReactionListListBridge.h"
#import "TGReactionListModels.h"
#import "TGReactionRowData.h"
#import "TGReactionPickerViewInternal.h"
#import "TGReactionService.h"
#import "TGContactsService.h"
#import "TGReactionModels.h"
#import "TGFileDownloadService.h"
#import "TGUserDisplayNameStore.h"
#import "TGSettingsService.h"
#import "TGProfileService.h"
#import "TGClient.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGActionSheet.h"
#import "TGSnackbar.h"
#import "UIViewController+TGListPopover.h"

@interface TGReactionListViewController () <TGReactionListListHandler> {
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
	BOOL _loadFailed;
	BOOL _canDelete;
	BOOL _canReport;
	int64_t _actionSenderId;
	NSString *_actionName;
	id _customEmojiObserverToken;
}

@property (nonatomic, strong) TGReactionListListBridge *list;

- (NSArray *)buildModels;
- (void)refreshIfLoaded;

@end

static const NSTimeInterval kReactionListReloadDelay = 0.15;

@implementation TGReactionListViewController

- (id)initWithMessage:(int64_t)messageId chatId:(int64_t)chatId chips:(NSArray *)chips {
	TGReactionListListBridge *list = [[TGReactionListListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self == nil)
		return nil;
	_list = list;
	list.handler = self;

	_messageId = messageId;
	_chatId = chatId;
	_rows = [[NSMutableArray alloc] init];
	_photos = [[NSMutableDictionary alloc] init];
	_photosRequested = [[NSMutableSet alloc] init];
	_nextOffset = nil;
	_selectedFilter = 0;

	NSMutableArray *filters = [[NSMutableArray alloc] init];
	[filters addObject:@""];
	for (TGReactionChip *chip in chips) {
		if (chip.custom)
			continue;
		if (chip.emoji.length > 0 && ![filters containsObject:chip.emoji])
			[filters addObject:chip.emoji];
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
	_loadFailed = NO;
	_totalCount = 0;
	[self refreshIfLoaded];
	[self loadMore];
}

- (void)customEmojiResolved {
	NSArray *resolved = TGReactionResolvedReactors(_rows, [TGReactionService customEmojiLookup]);
	if (resolved == _rows)
		return;
	[_rows setArray:resolved];
	[self refreshIfLoaded];
}

- (void)loadMore {
	if (_loading || _exhausted)
		return;
	_loading = YES;
	if (_rows.count == 0)
		[self refreshIfLoaded];

	NSInteger generation = _generation;
	__weak TGReactionListViewController *weakSelf = self;
	[TGReactionService addedReactionsForMessage:_messageId
										 inChat:_chatId
										  emoji:[self currentFilter]
										 offset:_nextOffset
										  limit:kListPageSize
									 completion:^(NSArray *reactors,
										 NSString *nextOffset,
										 NSInteger totalCount,
										 TDError *error) {
										 TGReactionListViewController *strongSelf = weakSelf;
										 if (strongSelf == nil || strongSelf->_generation != generation)
											 return;

										 strongSelf->_loading = NO;
										 if (error) {
											 strongSelf->_loadFailed = YES;
											 [strongSelf refreshIfLoaded];
											 return;
										 }
										 strongSelf->_loadFailed = NO;
										 [strongSelf->_rows addObjectsFromArray:TGReactionTypedElements(reactors, TGReactionReactor.class)];
										 if (totalCount > 0)
											 strongSelf->_totalCount = totalCount;

										 strongSelf->_nextOffset = [nextOffset isKindOfClass:[NSString class]] ? nextOffset : nil;
										 if (strongSelf->_nextOffset.length == 0 || reactors.count == 0)
											 strongSelf->_exhausted = YES;

										 [strongSelf refreshIfLoaded];
										 [strongSelf fetchPhotos];
									 }];
}

- (void)fetchPhotos {
	__weak TGReactionListViewController *weakSelf = self;
	for (TGReactionReactor *row in [_rows copy]) {
		int64_t senderId = row.senderId;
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
	[self performSelector:@selector(reloadNow) withObject:nil afterDelay:kReactionListReloadDelay];
}

- (void)reloadNow {
	[self refreshIfLoaded];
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
	return !_exhausted && !_loadFailed;
}

- (void)loadMoreRows {
	[self loadMore];
}

- (BOOL)loadFailed {
	return _loadFailed;
}

- (BOOL)loadFailedEmpty {
	return _loadFailed && _rows.count == 0;
}

- (void)retryLoadMore {
	_loadFailed = NO;
	[self loadMore];
}

- (NSString *)nameForRow:(TGReactionReactor *)row {
	if (row.name.length > 0)
		return row.name;

	int64_t senderId = row.senderId;
	if (senderId > 0) {
		NSString *known = [TGUserDisplayNameStore nameForUserId:senderId];
		if (known.length > 0)
			return known;
	}
	return TGStr_Reactions_UnknownReactor();
}

- (NSArray *)buildModels {
	NSMutableArray *models = [NSMutableArray arrayWithCapacity:_rows.count];
	for (TGReactionReactor *raw in _rows) {
		int64_t senderId = raw.senderId;
		[models addObject:[TGReactionRowData dataWithName:[self nameForRow:raw]
													emoji:raw.emoji
												 senderId:senderId
													photo:[_photos objectForKey:[NSNumber numberWithLongLong:senderId]]]];
	}
	return models;
}

- (void)refreshIfLoaded {
	if (!self.isViewLoaded)
		return;
	self.list.models = [self buildModels];
	[self refreshScreen];
}

#pragma mark list handler

- (void)loadModelsWithCompletion:(void (^)(TGReactionListModels *container, NSError *error))completion {
	TGReactionListModels *container = [[TGReactionListModels alloc] init];
	container.models = [self buildModels];
	completion(container, nil);
}

- (void)selectModel:(TGReactionRowData *)model {
	if (model.senderId == 0)
		return;
	[self openProfileForSender:model.senderId name:model.name];
}

- (void)longPressModel:(TGReactionRowData *)model {
	if (model.senderId == 0)
		return;
	NSString *identifier = [NSString stringWithFormat:@"reactors_%lu", (unsigned long)[self.list.models indexOfObjectIdenticalTo:model]];
	[self showModerationForSender:model.senderId name:model.name anchor:[self rectForRowWithIdentifier:identifier]];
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
	[TGContactsService privateChatWithUser:senderId completion:^(int64_t chatId, TDError *error) {
		onOpenProfile(chatId, senderId, name, nav);
	}];
}

- (void)showModerationForSender:(int64_t)senderId name:(NSString *)name anchor:(CGRect)anchor {
	if (!_canDelete && !_canReport)
		return;

	_actionSenderId = senderId;
	_actionName = name;

	NSMutableArray *actions = [[NSMutableArray alloc] init];
	int64_t messageId = _messageId;
	int64_t chatId = _chatId;
	__weak TGReactionListViewController *weakSelf = self;
	if (_canDelete) {
		[actions addObject:TGReactionListSheetAction(TGStr_Chat_AdminActionSheet_DeleteAllReactions(), TGActionSheetActionTypeDestructive, ^{
			[weakSelf moderateActionSenderWithRequest:^(int64_t senderId, void (^completion)(BOOL ok)) {
				[TGReactionService deleteReactionsFromSender:senderId onMessage:messageId inChat:chatId completion:completion];
			}];
		})];
		[actions addObject:TGReactionListSheetAction(TGStr_Chat_AdminActionSheet_DeleteAllSingle(_actionName), TGActionSheetActionTypeDestructive, ^{
			[weakSelf moderateActionSenderWithRequest:^(int64_t senderId, void (^completion)(BOOL ok)) {
				[TGReactionService deleteAllRecentReactionsFromSender:senderId inChat:chatId completion:completion];
			}];
		})];
	}
	if (_canReport) {
		[actions addObject:TGReactionListSheetAction(TGStr_ReportPeer_Report(), TGActionSheetActionTypeGeneric, ^{
			[weakSelf moderateActionSenderWithRequest:^(int64_t senderId, void (^completion)(BOOL ok)) {
				[TGReactionService reportReactionsFromSender:senderId onMessage:messageId inChat:chatId completion:completion];
			}];
		})];
	}
	[actions addObject:TGReactionListSheetAction(TGStr_Common_Cancel(), TGActionSheetActionTypeCancel, nil)];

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
	[sheet tg_showFromRect:anchor
					inView:self.tableView];
}

- (void)moderateActionSenderWithRequest:(void (^)(int64_t senderId, void (^completion)(BOOL ok)))request {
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
			[TGAlertView presentErrorWithTitle:TGStr_Error_CouldNotCompleteAction() message:nil];
			return;
		}
		[strongSelf removeRowsFromSender:senderId];
	};
	request(senderId, onModerationResult);
}

- (void)removeRowsFromSender:(int64_t)senderId {
	NSMutableArray *kept = [[NSMutableArray alloc] init];
	for (TGReactionReactor *row in _rows) {
		if (row.senderId != senderId)
			[kept addObject:row];
	}
	NSInteger removed = (NSInteger)_rows.count - (NSInteger)kept.count;
	[_rows setArray:kept];
	if (_totalCount >= removed)
		_totalCount -= removed;
	[self refreshIfLoaded];
}

@end

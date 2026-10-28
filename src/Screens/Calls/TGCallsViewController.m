#import "TGListBackground.h"
#import "TGCallsViewController.h"
#import "TGCallDetailScreen.h"
#import "TGTableScreenController.h"
#import "TGTableRow.h"
#import "TGCallsEmptyText.h"
#import "TGCallsRowText.h"
#import "TGCallsReloadPolicy.h"
#import "TGCallListCell.h"
#import "TGCallsScreen.h"
#import "TGCallsItem.h"
#import "TGCallsItemBuilder.h"
#import "TGFileDownloadService.h"
#import "TGCallService.h"
#import "TGSettingsService.h"
#import "TGUserDisplayNameStore.h"
#import "TGAvatarPrefetcher.h"
#import "TGAvatarRowKey.h"
#import "TGCallViewController.h"
#import "TGChatViewController.h"
#import "TGContactsViewController.h"
#import "TGProfileViewController.h"
#import "TGActionSheet.h"
#import "TGDateUtils.h"
#import "TGEmoji.h"
#import "TGIcons.h"
#import "TGImageDecode.h"
#import "TGTheme.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "RootViewController.h"
#import "TGSnackbar.h"
#import <QuartzCore/QuartzCore.h>

static const CGFloat kCallRowHeight = 51.0f;
static const NSInteger kCallPageSize = 50;
static const NSInteger kCallPhotoPrefetchRows = 12;
static const NSInteger kCallPhotoRetainRows = 40;

static BOOL TGCallsTabletLayout(void) {
	return [RootViewController isSplitLayoutActive];
}

#pragma mark - detail screen

@interface TGCallDetailViewController : TGTableScreenController
- (instancetype)initWithGroup:(NSDictionary *)group;
@end

#pragma mark - calls list

@interface TGCallsViewController () <TGCallsScreenSource>
@property (nonatomic, strong) NSArray *groups;
@property (nonatomic, strong) NSString *nextOffset;
@property (nonatomic, assign) BOOL onlyMissed;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL reachedEnd;
@property (nonatomic, assign) BOOL loadedOnce;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL tabRoot;
@property (nonatomic, strong) TGAvatarPrefetcher *avatarPrefetcher;
@property (nonatomic, strong) NSMutableSet *namesRequested;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;
@property (nonatomic, assign) NSInteger reloadGeneration;
@property (nonatomic, assign) BOOL pendingRebuild;
@property (nonatomic, assign) NSTimeInterval lastLoadedAt;
@property (nonatomic, assign) NSTimeInterval loadStartedAt;
@end

@implementation TGCallsViewController

- (instancetype)init {
	__block __weak TGCallsViewController *source = nil;
	self = [super initWithBuilder:^{ return TGCallsScreenBuild(source); } style:TGCallsScreenStyle()];
	if (!self)
		return nil;
	source = self;
	self.groups = [NSArray array];
	self.nextOffset = @"";
	self.namesRequested = [NSMutableSet set];
	self.avatarPrefetcher = [[TGAvatarPrefetcher alloc] initWithAvatarSide:kCallAvatarSide
															prefetchMargin:kCallPhotoPrefetchRows
															  retainMargin:kCallPhotoRetainRows];
	__weak typeof(self) weakSelf = self;
	self.avatarPrefetcher.rowCountProvider = ^NSInteger{
		return (NSInteger)weakSelf.groups.count;
	};
	self.avatarPrefetcher.rowKeyProvider = ^NSNumber *(NSInteger row) {
		TGCallsViewController *strongSelf = weakSelf;
		if (!strongSelf || row < 0 || row >= (NSInteger)strongSelf.groups.count)
			return nil;
		return [strongSelf.groups objectAtIndex:(NSUInteger)row][@"userId"];
	};
	self.avatarPrefetcher.fileIdProvider = ^NSNumber *(int64_t userId) {
		return [TGSettingsService photoFileIdForUserId:userId];
	};
	self.avatarPrefetcher.downloadProvider = ^(int64_t fileId, void (^completion)(NSString *path)) {
		[TGFileDownloadService downloadFile:fileId completion:completion];
	};
	self.avatarPrefetcher.photosChangedHandler = ^(NSNumber *key) {
		[weakSelf refreshScreen];
	};
	return self;
}

- (void)viewDidLoad {
	self.tabRoot = !self.pushedStandalone && self.navigationController.viewControllers.firstObject == self;
	[super viewDidLoad];
	self.avatarPrefetcher.tableView = self.tableView;
	[self reloadClearingRows:YES];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
	if (TGCallsShouldReloadOnAppear(self.loading, now - self.loadStartedAt,
			self.loadedOnce, now - self.lastLoadedAt))
		[self reloadClearingRows:NO];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	if (self.currentActionSheet) {
		TGActionSheet *sheet = self.currentActionSheet;
		[sheet dismissWithClickedButtonIndex:sheet.cancelButtonIndex animated:NO];
		self.currentActionSheet = nil;
	}
}

#pragma mark - screen state

- (NSString *)clearTitle {
	return TGStr_WebSearch_RecentSectionClear();
}

- (NSString *)rightTitle {
	return self.tabRoot ? TGStr_Calls_NewCall() : TGStr_Common_More();
}

- (void)rightPressed {
	if (self.tabRoot)
		[self newCallTapped];
	else
		[self moreTapped];
}

- (BOOL)isTabRoot {
	return self.tabRoot;
}

- (BOOL)hasCalls {
	return self.groups.count > 0;
}

- (BOOL)isLoading {
	return self.loading;
}

- (BOOL)didFail {
	return self.loadFailed && self.groups.count == 0;
}

- (BOOL)canLoadMore {
	return !self.loading && !self.reachedEnd && self.groups.count > 0;
}

- (NSString *)emptyText {
	BOOL settled = self.loadedOnce && !self.loading && (self.reachedEnd || self.loadFailed);
	NSString *text = TGCallsEmptyText(settled, self.loadFailed, self.onlyMissed, self.groups.count);
	return text.length ? text : nil;
}

#pragma mark - mode switch

- (NSArray *)modeTitles {
	return @[TGStr_Calls_All(), TGStr_Calls_Missed()];
}

- (NSInteger)modeIndex {
	return self.onlyMissed ? 1 : 0;
}

- (void)selectMode:(NSInteger)index {
	BOOL missed = index == 1;
	if (missed == self.onlyMissed)
		return;
	self.onlyMissed = missed;
	[self.tableView setContentOffset:CGPointZero animated:NO];
	[self reloadClearingRows:YES];
}

#pragma mark - loading

- (void)reloadClearingRows:(BOOL)clear {
	self.reloadGeneration++;
	self.pendingRebuild = YES;
	self.nextOffset = @"";
	self.reachedEnd = NO;
	self.loading = NO;
	if (clear)
		self.groups = [NSArray array];
	[self refreshScreen];
	[self loadNextPage];
}

- (void)loadNextPage {
	if (self.loading || self.reachedEnd)
		return;
	self.loading = YES;
	self.loadStartedAt = [NSDate timeIntervalSinceReferenceDate];

	NSInteger generation = self.reloadGeneration;
	BOOL missed = self.onlyMissed;
	NSString *offset = self.nextOffset ?: @"";
	[self refreshScreen];
	__weak typeof(self) weakSelf = self;

	[TGCallService callHistoryOnlyMissed:missed
								  offset:offset
								   limit:kCallPageSize
							  completion:^(NSArray *calls, NSString *nextOffset, BOOL failed) {
								  TGCallsViewController *strongSelf = weakSelf;
								  if (!strongSelf || strongSelf.reloadGeneration != generation)
									  return;
								  strongSelf.loading = NO;
								  if (!calls) {
									  strongSelf.loadedOnce = YES;
									  strongSelf.loadFailed = failed;
									  [strongSelf refreshScreen];
									  return;
								  }
								  strongSelf.loadedOnce = YES;
								  strongSelf.loadFailed = NO;
								  strongSelf.lastLoadedAt = [NSDate timeIntervalSinceReferenceDate];

								  if (calls.count == 0 || !nextOffset.length)
									  strongSelf.reachedEnd = YES;
								  strongSelf.nextOffset = nextOffset ?: @"";

								  if (strongSelf.pendingRebuild) {
									  strongSelf.pendingRebuild = NO;
									  strongSelf.groups = [NSArray array];
									  [strongSelf.avatarPrefetcher.photosRequested removeAllObjects];
								  }
								  if (calls.count)
									  [strongSelf appendCalls:calls];

								  [strongSelf refreshScreen];
								  [strongSelf resolveMissingNames];
								  [strongSelf.avatarPrefetcher fetchPhotosForRows];
							  }];
}

- (void)appendCalls:(NSArray *)calls {
	NSMutableArray *merged = [self.groups mutableCopy];

	for (NSDictionary *call in calls) {
		NSMutableDictionary *last = [merged lastObject];
		BOOL sameRun = last != nil && [last[@"userId"] longLongValue] == [call[@"userId"] longLongValue] && [last[@"missed"] boolValue] == [call[@"missed"] boolValue] && [last[@"declined"] boolValue] == [call[@"declined"] boolValue] && [last[@"outgoing"] boolValue] == [call[@"outgoing"] boolValue];

		if (sameRun) {
			[last[@"calls"] addObject:call];
			continue;
		}

		NSMutableDictionary *group = [NSMutableDictionary dictionary];
		group[@"userId"] = call[@"userId"];
		group[@"chatId"] = call[@"chatId"];
		group[@"name"] = call[@"name"] ?: @"";
		group[@"missed"] = call[@"missed"];
		group[@"declined"] = call[@"declined"];
		group[@"outgoing"] = call[@"outgoing"];
		group[@"video"] = call[@"video"];
		group[@"date"] = call[@"date"];
		group[@"calls"] = [NSMutableArray arrayWithObject:call];
		[merged addObject:group];
	}

	self.groups = merged;
}

- (void)resolveMissingNames {
	__weak typeof(self) weakSelf = self;
	for (NSMutableDictionary *group in self.groups) {
		NSString *name = group[@"name"];
		if ([name isKindOfClass:NSString.class] && name.length)
			continue;
		NSNumber *key = group[@"userId"];
		if (!key || [self.namesRequested containsObject:key])
			continue;
		[self.namesRequested addObject:key];
		[TGUserDisplayNameStore ensureUserName:[key longLongValue] completion:^{
			TGCallsViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			NSString *resolved = [TGUserDisplayNameStore nameForUserId:[key longLongValue]];
			if (!resolved.length)
				return;
			for (NSMutableDictionary *entry in strongSelf.groups)
				if ([entry[@"userId"] isEqualToNumber:key])
					entry[@"name"] = resolved;
			[strongSelf refreshScreen];
		}];
	}
}

#pragma mark - avatars

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
	[self.avatarPrefetcher fetchPhotosForRowsThrottled];
}

- (void)scrollViewDidEndDragging:(UIScrollView *)scrollView willDecelerate:(BOOL)decelerate {
	if (!decelerate)
		[self.avatarPrefetcher fetchPhotosForRows];
}

- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView {
	[self.avatarPrefetcher fetchPhotosForRows];
}

#pragma mark - rows

- (NSArray *)callRows {
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:self.groups.count];
	__weak typeof(self) weakSelf = self;
	[self.groups enumerateObjectsUsingBlock:^(NSDictionary *group, NSUInteger index, BOOL *stop) {
		NSNumber *key = group[@"userId"];
		UIImage *photo = key ? [self.avatarPrefetcher.photos objectForKey:key] : nil;
		TGCallsItem *item = [TGCallsItemBuilder itemFromGroup:group photo:photo];
		NSString *identifier = [NSString stringWithFormat:@"call_%lu", (unsigned long)index];
		TGTableRow *row = [[TGTableRow componentRowWithIdentifier:identifier
														   height:(NSInteger)kCallRowHeight
															 data:item]
			tappedWith:^{
				[weakSelf openDetailForGroup:group];
			}];
		[rows addObject:row];
	}];
	return rows;
}

- (void)openTarget:(UIViewController *)target {
	if (!target)
		return;
	if (TGCallsTabletLayout() && [RootViewController pushInDetail:target])
		return;
	[self.navigationController pushViewController:target animated:YES];
}

- (void)openDetailForGroup:(NSDictionary *)group {
	[self openTarget:[[TGCallDetailViewController alloc] initWithGroup:group]];
}

#pragma mark - placing a call

- (UIView *)sheetHostView {
	if (self.navigationController.view)
		return self.navigationController.view;
	return self.view;
}

- (void)moreTapped {
	NSMutableArray *actions = [NSMutableArray arrayWithObject:
			[[TGActionSheetAction alloc] initWithTitle:TGStr_Calls_NewCall() action:@"newCall"]];
	if (self.groups.count) {
		TGActionSheetAction *clearAction = [TGActionSheetAction alloc];
		clearAction = [clearAction initWithTitle:TGStr_CallList_DeleteAll()
										  action:@"clear"
											type:TGActionSheetActionTypeDestructive];
		[actions addObject:clearAction];
	}
	TGActionSheetAction *cancelAction = [TGActionSheetAction alloc];
	cancelAction = [cancelAction initWithTitle:TGStr_Common_Cancel()
										action:@"cancel"
										  type:TGActionSheetActionTypeCancel];
	[actions addObject:cancelAction];

	__weak typeof(self) weakSelf = self;
	self.currentActionSheet = [[TGActionSheet alloc]
		initWithTitle:nil
			  actions:actions
		  actionBlock:^(__unused id target, NSString *action) {
			  TGCallsViewController *strongSelf = weakSelf;
			  if (strongSelf)
				  strongSelf.currentActionSheet = nil;
			  if (!strongSelf)
				  return;
			  if ([action isEqualToString:@"newCall"])
				  [strongSelf newCallTapped];
			  else if ([action isEqualToString:@"clear"])
				  [strongSelf clearHistoryTapped];
		  }
			   target:self];
	[self.currentActionSheet tg_showFromBarButtonItem:self.navigationItem.rightBarButtonItem inView:[self sheetHostView]];
}

- (void)clearHistoryTapped {
	if (!self.groups.count)
		return;

	TGActionSheetAction *clearForMeAction = [TGActionSheetAction alloc];
	clearForMeAction = [clearForMeAction initWithTitle:TGStr_CallList_DeleteAllForMe()
												 action:@"clearForMe"
												   type:TGActionSheetActionTypeDestructive];
	TGActionSheetAction *clearForEveryoneAction = [TGActionSheetAction alloc];
	clearForEveryoneAction = [clearForEveryoneAction initWithTitle:TGStr_CallList_DeleteAllForEveryone()
															 action:@"clearForEveryone"
															   type:TGActionSheetActionTypeDestructive];
	TGActionSheetAction *cancelAction = [TGActionSheetAction alloc];
	cancelAction = [cancelAction initWithTitle:TGStr_Common_Cancel()
										action:@"cancel"
										  type:TGActionSheetActionTypeCancel];
	NSArray *actions = [NSArray arrayWithObjects:clearForMeAction, clearForEveryoneAction, cancelAction, nil];

	__weak typeof(self) weakSelf = self;
	self.currentActionSheet = [[TGActionSheet alloc]
		initWithTitle:TGStr_CallList_DeleteAll()
			  actions:actions
		  actionBlock:^(__unused id target, NSString *action) {
			  TGCallsViewController *strongSelf = weakSelf;
			  if (strongSelf)
				  strongSelf.currentActionSheet = nil;
			  BOOL forEveryone = [action isEqualToString:@"clearForEveryone"];
			  if ((!forEveryone && ![action isEqualToString:@"clearForMe"]) || !strongSelf)
				  return;
			  [TGCallService clearCallHistoryForEveryone:forEveryone completion:^(TDError *error) {
				  TGCallsViewController *innerSelf = weakSelf;
				  if (!innerSelf)
					  return;
				  if (!error) {
					  [innerSelf reloadClearingRows:YES];
					  return;
				  }
				  [TGSnackbar showInView:[innerSelf sheetHostView]
									text:TGStr_CallList_CouldNotClearHistory()
								 seconds:2
								onCommit:nil];
			  }];
		  }
			   target:self];
	[self.currentActionSheet tg_showFromBarButtonItem:self.navigationItem.leftBarButtonItem inView:[self sheetHostView]];
}

- (void)newCallTapped {
	TGContactsViewController *contacts = [[TGContactsViewController alloc] init];
	contacts.title = TGStr_Calls_NewCall();
	contacts.pickerMode = YES;

	__weak typeof(self) weakSelf = self;
	contacts.onUserPicked = ^(int64_t userId, NSString *name) {
		TGCallsViewController *strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf confirmCallToUser:userId name:name];
	};
	[self.navigationController pushViewController:contacts animated:YES];
}

- (void)confirmCallToUser:(int64_t)userId name:(NSString *)name {
	if (userId == 0)
		return;

	NSString *shown = name.length ? name : TGStr_User_DeletedAccount();
	NSArray *actions = [NSArray arrayWithObjects:
			[[TGActionSheetAction alloc] initWithTitle:TGStr_Conversation_Call() action:@"call"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel"
											  type:TGActionSheetActionTypeCancel],
		nil];

	__weak typeof(self) weakSelf = self;
	self.currentActionSheet = [[TGActionSheet alloc]
		initWithTitle:TGStr_NewCall_ActionCallSingle(shown)
			  actions:actions
		  actionBlock:^(__unused id target, NSString *action) {
			  TGCallsViewController *strongSelf = weakSelf;
			  if (strongSelf)
				  strongSelf.currentActionSheet = nil;
			  if (![action isEqualToString:@"call"])
				  return;
			  [TGCallViewController presentForUserId:userId name:name outgoing:YES video:NO];
		  }
			   target:self];
	UIView *view = [self sheetHostView];
	[self.currentActionSheet tg_showFromRect:CGRectMake(CGRectGetMidX(view.bounds), CGRectGetMidY(view.bounds), 1, 1) inView:view];
}

@end

#pragma mark - detail screen

@interface TGCallDetailViewController () <TGCallDetailScreenSource>
@property (nonatomic, strong) NSDictionary *group;
@property (nonatomic, strong) NSArray *calls;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;
@end

@implementation TGCallDetailViewController

- (instancetype)initWithGroup:(NSDictionary *)group {
	__block __weak TGCallDetailViewController *source = nil;
	self = [super initWithBuilder:^{ return TGCallDetailScreenBuild(source); } style:TGCallDetailScreenStyle()];
	if (self) {
		source = self;
		self.group = group;
		self.calls = [group[@"calls"] isKindOfClass:NSArray.class] ? [group[@"calls"] copy] : @[];
	}
	return self;
}

- (int64_t)userId {
	return [self.group[@"userId"] longLongValue];
}

- (NSString *)peerName {
	return TGCallsDisplayName(self.group);
}

- (NSString *)kindText {
	NSInteger total = (NSInteger)self.calls.count;
	NSString *kindText = TGCallsKindText([self.calls firstObject] ?: self.group);
	return total > 1 ? [NSString stringWithFormat:@"%@ (%d)", kindText, (int)total] : kindText;
}

- (NSString *)callsHeader {
	return self.calls.count > 1 ? TGStr_CallSettings_RecentCalls() : TGStr_Conversation_Call();
}

- (NSArray *)callRows {
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:self.calls.count];
	[self.calls enumerateObjectsUsingBlock:^(NSDictionary *call, NSUInteger index, BOOL *stop) {
		NSString *identifier = [NSString stringWithFormat:@"call_%lu", (unsigned long)index];
		BOOL outgoing = [call[@"outgoing"] boolValue];
		TGTableRow *row = [[TGTableRow imageRowWithIdentifier:identifier
														title:TGCallsSubtitleText(call)
													 subtitle:[TGDateUtils stringForMessageListDate:[call[@"date"] intValue]]
														image:[TGIcons callArrowOutgoing:outgoing missed:TGCallsWasMissedByMe(call)]
													   action:nil]
			destructiveTitleWhen:TGCallsWasMissedByMe(call)];
		[rows addObject:row];
	}];
	return rows;
}

- (void)openTarget:(UIViewController *)target {
	if (!target)
		return;
	if (TGCallsTabletLayout() && [RootViewController pushInDetail:target])
		return;
	[self.navigationController pushViewController:target animated:YES];
}

- (void)openProfile {
	[self openTarget:[[TGProfileViewController alloc]
						 initWithChatId:[self.group[@"chatId"] longLongValue]
								 userId:[self userId]
								  title:[self peerName]]];
}

- (void)openConversation {
	int64_t chatId = [self.group[@"chatId"] longLongValue];
	NSString *name = [self peerName];
	if (chatId == 0)
		return;
	TGChatViewController *chat = [[TGChatViewController alloc] init];
	chat.chatId = chatId;
	chat.chatTitle = name;
	[self openTarget:chat];
}

- (void)confirmCall {
	int64_t userId = [self userId];
	if (userId == 0)
		return;
	NSString *name = [self peerName];
	NSArray *actions = [NSArray arrayWithObjects:
			[[TGActionSheetAction alloc] initWithTitle:TGStr_Conversation_Call() action:@"call"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel"
											  type:TGActionSheetActionTypeCancel],
		nil];

	__weak typeof(self) weakSelf = self;
	self.currentActionSheet = [[TGActionSheet alloc]
		initWithTitle:TGStr_NewCall_ActionCallSingle(name)
			  actions:actions
		  actionBlock:^(__unused id target, NSString *action) {
			  TGCallDetailViewController *strongSelf = weakSelf;
			  if (strongSelf)
				  strongSelf.currentActionSheet = nil;
			  if (![action isEqualToString:@"call"])
				  return;
			  [TGCallViewController presentForUserId:userId name:name outgoing:YES video:NO];
		  }
			   target:self];
	[self.currentActionSheet tg_showFromRect:[self rectForRowWithIdentifier:@"call"] inView:self.tableView];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	if (self.currentActionSheet) {
		TGActionSheet *sheet = self.currentActionSheet;
		[sheet dismissWithClickedButtonIndex:sheet.cancelButtonIndex animated:NO];
		self.currentActionSheet = nil;
	}
}

@end

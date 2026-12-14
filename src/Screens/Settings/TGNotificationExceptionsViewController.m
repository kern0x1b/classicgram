#import "TGNotificationExceptionsViewController.h"
#import "TGNotificationCatalog.h"
#import "TGNotificationExceptionsListBridge.h"
#import "TGNotificationExceptionsModels.h"
#import "TGNotificationExceptionFields.h"
#import "TGChatNotificationDraft.h"
#import "TDError.h"
#import "TGSettingsService.h"
#import "TGPopupMenu.h"
#import "TGSnackbar.h"
#import "TGTableRow.h"
#import "TGTheme.h"
#import "TGListLoadFailure.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *const TGSettingsStoriesExceptionsScope = @"stories";

@interface TGNotificationExceptionsViewController () <TGNotificationExceptionsListHandler>

@property (nonatomic, strong) NSString *exceptionsScope;
@property (nonatomic, strong) NSArray *exceptions;
@property (nonatomic, assign) BOOL exceptionsLoaded;
@property (nonatomic, assign) BOOL exceptionsFailed;
@property (nonatomic, strong) TGNotificationExceptionsListBridge *list;
@property (nonatomic, strong) id notificationUpdateObserverToken;

@end

@implementation TGNotificationExceptionsViewController

- (instancetype)initWithScope:(NSString *)scope {
	TGNotificationExceptionsListBridge *list = [[TGNotificationExceptionsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	_exceptionsScope = scope;
	_exceptions = @[];
	return self;
}

- (void)dealloc {
	if (_notificationUpdateObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_notificationUpdateObserverToken];
}

- (void)viewDidLoad {
	[super viewDidLoad];

	__weak typeof(self) weakSelf = self;
	self.notificationUpdateObserverToken = [TGNotificationUpdate
		observeObject:nil
				queue:nil
				block:^(TGNotificationUpdatePayload *payload) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					if (!strongSelf.isViewLoaded || !strongSelf.view.window)
						return;
					[strongSelf reload];
				}];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[self.list loadWithCompletion:^(NSError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf refreshScreen];
	}];
}

- (NSArray *)exceptionModels {
	BOOL stories = [self.exceptionsScope isEqualToString:TGSettingsStoriesExceptionsScope];
	NSMutableArray *models = [NSMutableArray arrayWithCapacity:self.exceptions.count];
	for (NSDictionary *chat in self.exceptions) {
		if (![chat isKindOfClass:[NSDictionary class]])
			continue;
		if (![chat[@"id"] longLongValue])
			continue;
		NSMutableDictionary *model = [chat mutableCopy];
		model[@"stories"] = @(stories);
		[models addObject:model];
	}
	return models;
}

- (void)loadModelsWithCompletion:(void (^)(TGNotificationExceptionsModels *container, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	void (^received)(NSArray *, TDError *) = ^(NSArray *chats, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.exceptionsFailed = error != nil;
		if (!error)
			strongSelf.exceptions = chats ?: @[];
		strongSelf.exceptionsLoaded = YES;
		if (error) {
			TGNotificationExceptionsModels *container = [[TGNotificationExceptionsModels alloc] init];
			completion(container, [NSError errorWithDomain:@"TGNotificationExceptions" code:error.code userInfo:nil]);
		} else {
			TGNotificationExceptionsModels *container = [[TGNotificationExceptionsModels alloc] init];
			container.models = [strongSelf exceptionModels];
			completion(container, nil);
		}
	};
	if ([self.exceptionsScope isEqualToString:TGSettingsStoriesExceptionsScope]) {
		[TGSettingsService storyNotificationExceptionsWithCompletion:received];
		return;
	}
	[TGSettingsService notificationExceptionsForScope:self.exceptionsScope compareSound:YES completion:received];
}

- (NSString *)screenTitle {
	return [self.exceptionsScope isEqualToString:TGSettingsStoriesExceptionsScope]
		? TGStr_Settings_StoryExceptionsTitle()
		: TGStr_Notifications_MessageNotificationsExceptions();
}

- (NSString *)exceptionsFooter {
	return [self.exceptionsScope isEqualToString:TGSettingsStoriesExceptionsScope]
		? TGStr_NotificationExceptions_StoryOverrideFooter()
		: TGStr_NotificationExceptions_ChatOverrideFooter();
}

- (BOOL)isLoading {
	return !self.exceptionsLoaded && !TGListShowsLoadFailureNotice(self.exceptionsFailed, self.exceptions.count);
}

- (BOOL)loadFailedNotice {
	return TGListShowsLoadFailureNotice(self.exceptionsFailed, self.exceptions.count);
}

- (void)selectModel:(NSDictionary *)model {
	int64_t chatId = [model[@"id"] longLongValue];
	if (!chatId)
		return;
	if ([self.exceptionsScope isEqualToString:TGSettingsStoriesExceptionsScope]) {
		[self removeExceptionForChatId:chatId];
		return;
	}
	[self showNotificationOptionsForExceptionChat:chatId];
}

- (void)removeExceptionAt:(NSInteger)index {
	if (index < 0 || (NSUInteger)index >= self.exceptions.count)
		return;
	NSDictionary *chat = self.exceptions[(NSUInteger)index];
	if (![chat isKindOfClass:[NSDictionary class]])
		return;
	NSMutableArray *rest = [self.exceptions mutableCopy];
	[rest removeObjectAtIndex:(NSUInteger)index];
	self.exceptions = rest;
	self.list.models = [self exceptionModels];
	[self resetExceptionChat:chat atIndex:(NSUInteger)index];
}

- (void)showNotificationOptionsForExceptionChat:(int64_t)chatId {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService notificationSettingsForChat:chatId completion:^(TGChatNotificationDraft *draft, TDError *error) {
		(void)error;
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!draft)
			return;

		BOOL muted = draft.muted;
		BOOL preview = draft.showPreview;

		NSArray *items = @[
			@{@"title" : muted ? TGStr_ChatList_Context_Unmute() : TGStr_ChatList_Context_Mute()},
			@{@"title" : preview ? TGStr_Notification_Exceptions_PreviewAlwaysOff() : TGStr_Notification_Exceptions_PreviewAlwaysOn()},
			@{@"title" : TGStr_Notifications_ExceptionsResetToDefaults()},
		];

		NSString *identifier = [NSString stringWithFormat:@"section1_%lld", chatId];
		CGRect rowFrame = [strongSelf rectForRowWithIdentifier:identifier];
		CGPoint point = [strongSelf.tableView convertPoint:CGPointMake(CGRectGetMidX(rowFrame), CGRectGetMidY(rowFrame))
											 toView:strongSelf.navigationController.view];

		[TGPopupMenu showItems:items atPoint:point inView:strongSelf.navigationController.view
					  onChoice:^(NSInteger choice, NSString *title) {
						  (void)title;
						  __strong typeof(weakSelf) innerSelf = weakSelf;
						  if (!innerSelf)
							  return;
						  if (choice == 0)
							  [innerSelf showMuteDurationsForExceptionChat:chatId muted:muted];
						  else if (choice == 1)
							  [innerSelf togglePreviewForExceptionChat:chatId currentlyOn:preview];
						  else if (choice == 2)
							  [innerSelf removeExceptionForChatId:chatId];
					  }];
	}];
}

- (void)reportExceptionSettingCouldNotBeChanged {
	[TGSnackbar showInView:self.view
					   text:TGStr_Toast_CouldNotChangeNotificationSettings()
					seconds:2
				   onCommit:nil];
}

- (void)showMuteDurationsForExceptionChat:(int64_t)chatId muted:(BOOL)muted {
	__weak typeof(self) weakSelf = self;
	if (muted) {
		[TGSettingsService setChat:chatId muteForSeconds:0 completion:^(TDError *error) {
			if (!error)
				return;
			__strong typeof(weakSelf) strongSelf = weakSelf;
			[strongSelf reportExceptionSettingCouldNotBeChanged];
		}];
		return;
	}

	NSArray *items = @[
		@{@"title" : TGStr_Notification_Mute1h()},
		@{@"title" : TGStr_MuteFor_Hours(8)},
		@{@"title" : TGStr_MuteFor_Days_2()},
		@{@"title" : TGStr_MuteFor_Forever()},
	];
	NSArray *seconds = @[ @(3600), @(8 * 3600), @(2 * 24 * 3600), @([TGSettingsService notificationMuteForever]) ];

	[TGPopupMenu showItems:items atPoint:self.view.center inView:self.navigationController.view
				  onChoice:^(NSInteger choice, NSString *title) {
					  (void)title;
					  __strong typeof(weakSelf) strongSelf = weakSelf;
					  if (!strongSelf || choice < 0 || choice >= (NSInteger)seconds.count)
						  return;
					  [TGSettingsService setChat:chatId
								  muteForSeconds:[seconds[choice] integerValue]
									  completion:^(TDError *error) {
						  if (!error)
							  return;
						  __strong typeof(weakSelf) innerSelf = weakSelf;
						  [innerSelf reportExceptionSettingCouldNotBeChanged];
					  }];
				  }];
}

- (void)togglePreviewForExceptionChat:(int64_t)chatId currentlyOn:(BOOL)preview {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService updateChat:chatId
							 edit:^(TGChatNotificationDraft *draft) {
								 draft.showPreview = !preview;
								 draft.useDefaultShowPreview = NO;
							 }
					   completion:^(TDError *error) {
		if (!error)
			return;
		__strong typeof(weakSelf) strongSelf = weakSelf;
		[strongSelf reportExceptionSettingCouldNotBeChanged];
	}];
}

- (void)removeExceptionForChatId:(int64_t)chatId {
	NSUInteger row = [self.exceptions indexOfObjectPassingTest:
			^BOOL(NSDictionary *chat, NSUInteger idx, BOOL *stop) {
				(void)idx;
				(void)stop;
				return [chat[@"id"] longLongValue] == chatId;
			}];
	if (row == NSNotFound)
		return;

	NSDictionary *removed = self.exceptions[row];
	NSMutableArray *rest = [self.exceptions mutableCopy];
	[rest removeObjectAtIndex:row];
	self.exceptions = rest;
	self.list.models = [self exceptionModels];
	[self refreshScreen];
	[self resetExceptionChat:removed atIndex:row];
}

- (void)resetExceptionChat:(NSDictionary *)removed atIndex:(NSUInteger)row {
	int64_t chatId = [removed[@"id"] longLongValue];
	if ([self.exceptionsScope isEqualToString:TGSettingsStoriesExceptionsScope]) {
		[TGSettingsService setChat:chatId storiesMuted:NO];
		return;
	}

	__weak typeof(self) weakSelf = self;
	[TGSettingsService resetNotificationSettingsForChat:chatId
											  completion:^(TDError *error) {
		if (!error)
			return;
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSMutableArray *restored = [strongSelf.exceptions mutableCopy];
		NSUInteger insertAt = MIN(row, restored.count);
		[restored insertObject:removed atIndex:insertAt];
		strongSelf.exceptions = restored;
		strongSelf.list.models = [strongSelf exceptionModels];
		[strongSelf refreshScreen];
		[TGSnackbar showInView:strongSelf.view
						   text:TGStr_Toast_CouldNotChangeNotificationException()
						seconds:2
					   onCommit:nil];
	}];
}

@end

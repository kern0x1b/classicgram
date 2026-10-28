#import "TGNotificationExceptionsViewController.h"
#import "TGNotificationExceptionsScreen.h"
#import "TGClient+Notifications.h"
#import "TGChatNotificationDraft.h"
#import "TGSettingsService.h"
#import "TGPopupMenu.h"
#import "TGSnackbar.h"
#import "TGTableRow.h"
#import "TGTheme.h"
#import "TGListLoadFailure.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *const TGSettingsStoriesExceptionsScope = @"stories";

@interface TGNotificationExceptionsViewController () <TGNotificationExceptionsScreenSource, UIAlertViewDelegate>

@property (nonatomic, strong) NSString *exceptionsScope;
@property (nonatomic, strong) NSArray *exceptions;
@property (nonatomic, assign) BOOL exceptionsLoaded;
@property (nonatomic, assign) BOOL exceptionsFailed;
@property (nonatomic, strong) id notificationUpdateObserverToken;

@end

@implementation TGNotificationExceptionsViewController

- (instancetype)initWithScope:(NSString *)scope {
	__block __weak TGNotificationExceptionsViewController *source = nil;
	self = [super initWithBuilder:^{ return TGNotificationExceptionsScreenBuild(source); } style:TGNotificationExceptionsScreenStyle()];
	if (!self)
		return nil;
	source = self;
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
	self.notificationUpdateObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGNotificationUpdateNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					TGNotificationExceptionsViewController *strongSelf = weakSelf;
					if (!strongSelf)
						return;
					if (!strongSelf.isViewLoaded || !strongSelf.view.window)
						return;
					[strongSelf loadExceptions];
				}];
	[self loadExceptions];
}

- (void)receivedExceptions:(NSArray *)chats failed:(BOOL)failed {
	self.exceptionsFailed = failed;
	if (!failed)
		self.exceptions = chats;
	self.exceptionsLoaded = YES;
	[self refreshScreen];
}

- (void)loadExceptions {
	__weak typeof(self) weakSelf = self;
	if ([self.exceptionsScope isEqualToString:TGSettingsStoriesExceptionsScope]) {
		[TGSettingsService storyNotificationExceptionsWithCompletion:^(NSArray *chats, BOOL failed) {
			[weakSelf receivedExceptions:chats failed:failed];
		}];
		return;
	}
	[TGSettingsService notificationExceptionsForScope:self.exceptionsScope compareSound:YES completion:^(NSArray *chats, TDError *error) {
		[weakSelf receivedExceptions:chats failed:error != nil];
	}];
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

- (BOOL)canClearExceptions {
	if ([self.exceptionsScope isEqualToString:TGSettingsStoriesExceptionsScope])
		return NO;
	return self.exceptions.count > 0;
}

- (NSArray *)exceptionRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSDictionary *chat in self.exceptions) {
		if (![chat isKindOfClass:[NSDictionary class]])
			continue;
		int64_t chatId = [chat[@"id"] longLongValue];
		if (chatId == 0)
			continue;

		NSString *title = [chat[@"title"] isKindOfClass:[NSString class]] ? chat[@"title"] : nil;
		NSString *detail = nil;
		if ([self.exceptionsScope isEqualToString:TGSettingsStoriesExceptionsScope]) {
			detail = TGStr_Notifications_ExceptionsMuted();
		} else {
			NSMutableArray *parts = [NSMutableArray array];
			[parts addObject:[chat[@"muted"] boolValue]
				? TGStr_Notifications_ExceptionsMuted()
				: TGStr_Notifications_ExceptionsUnmuted()];
			if (chat[@"showPreview"])
				[parts addObject:[chat[@"showPreview"] boolValue]
					? TGStr_Notifications_ExceptionsPreviewOn()
					: TGStr_Notifications_ExceptionsPreviewOff()];
			if ([chat[@"customSound"] boolValue])
				[parts addObject:TGStr_Notifications_ExceptionsCustomSound()];
			detail = [parts componentsJoinedByString:@", "];
		}

		NSString *identifier = [NSString stringWithFormat:@"exception.%lld", chatId];
		TGTableRow *row = [[TGTableRow subtitleRowWithIdentifier:identifier
			title:title.length ? title : TGStr_ChatList_UnnamedChat()
			subtitle:detail
			action:^{
				[weakSelf tapExceptionChat:chatId identifier:identifier];
			}] styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO];
		[rows addObject:row];
	}
	return rows;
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
	[self resetExceptionChat:chat atIndex:(NSUInteger)index];
}

- (void)tapExceptionChat:(int64_t)chatId identifier:(NSString *)identifier {
	if ([self.exceptionsScope isEqualToString:TGSettingsStoriesExceptionsScope]) {
		[self removeExceptionForChatId:chatId];
		return;
	}
	[self showNotificationOptionsForExceptionChat:chatId identifier:identifier];
}

- (void)confirmClearExceptions {
	UIAlertView *confirm = [[UIAlertView alloc]
			initWithTitle:TGStr_Notifications_DeleteAllExceptions()
				  message:TGStr_Notification_Exceptions_DeleteAllConfirmation()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Notification_Exceptions_DeleteAll(), nil];
	confirm.tag = 407;
	[confirm show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (alertView.tag != 407 || buttonIndex == alertView.cancelButtonIndex)
		return;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService clearNotificationExceptionsForScope:self.exceptionsScope completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.view
							  text:TGStr_Toast_CouldNotChangeNotificationSettings()
						   seconds:2
						  onCommit:nil];
			return;
		}
		strongSelf.exceptions = @[];
		strongSelf.exceptionsLoaded = YES;
		[strongSelf refreshScreen];
	}];
}

- (void)showNotificationOptionsForExceptionChat:(int64_t)chatId identifier:(NSString *)identifier {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] notificationSettingsForChat:chatId completion:^(TGChatNotificationDraft *draft, TDError *error) {
		(void)error;
		TGNotificationExceptionsViewController *strongSelf = weakSelf;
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

		CGRect rowFrame = [strongSelf rectForRowWithIdentifier:identifier];
		CGPoint point = [strongSelf.tableView convertPoint:CGPointMake(CGRectGetMidX(rowFrame), CGRectGetMidY(rowFrame))
											 toView:strongSelf.navigationController.view];

		[TGPopupMenu showItems:items atPoint:point inView:strongSelf.navigationController.view
					  onChoice:^(NSInteger choice, NSString *title) {
						  (void)title;
						  TGNotificationExceptionsViewController *innerSelf = weakSelf;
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
		[[TGClient shared] setChat:chatId muteForSeconds:0 completion:^(TDError *error) {
			if (!error)
				return;
			TGNotificationExceptionsViewController *strongSelf = weakSelf;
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
	NSArray *seconds = @[ @(3600), @(8 * 3600), @(2 * 24 * 3600), @(kNotificationMuteForever) ];

	[TGPopupMenu showItems:items atPoint:self.view.center inView:self.navigationController.view
				  onChoice:^(NSInteger choice, NSString *title) {
					  (void)title;
					  TGNotificationExceptionsViewController *strongSelf = weakSelf;
					  if (!strongSelf || choice < 0 || choice >= (NSInteger)seconds.count)
						  return;
					  [[TGClient shared] setChat:chatId
								  muteForSeconds:[seconds[choice] integerValue]
									  completion:^(TDError *error) {
						  if (!error)
							  return;
						  TGNotificationExceptionsViewController *innerSelf = weakSelf;
						  [innerSelf reportExceptionSettingCouldNotBeChanged];
					  }];
				  }];
}

- (void)togglePreviewForExceptionChat:(int64_t)chatId currentlyOn:(BOOL)preview {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] updateChat:chatId
							 edit:^(TGChatNotificationDraft *draft) {
								 draft.showPreview = !preview;
								 draft.useDefaultShowPreview = NO;
							 }
					   completion:^(TDError *error) {
		if (!error)
			return;
		TGNotificationExceptionsViewController *strongSelf = weakSelf;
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
		[strongSelf refreshScreen];
		[TGSnackbar showInView:strongSelf.view
						   text:TGStr_Toast_CouldNotChangeNotificationException()
						seconds:2
					   onCommit:nil];
	}];
}

@end

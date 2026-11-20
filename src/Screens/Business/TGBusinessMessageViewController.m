#import "TGBusinessMessageViewController.h"
#import "TGBusinessMessageListBridge.h"
#import "TGBusinessMessageEnabledFields.h"
#import "TGBusinessMessageMessageFields.h"
#import "TGBusinessMessageRecipientsFields.h"
#import "TGBusinessMessageScheduleFields.h"
#import "TGNotificationCatalog.h"
#import "TGFormSaveState.h"
#import "TDError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGBusinessService.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGQuickReplyListViewController.h"
#import "TGMessagesDerivation.h"
#import "TDLib.h"

static NSString *TGBMDayText(NSInteger days) {
	return TGStr_MessageTimer_Days(days);
}

static NSString *TGBMScheduleText(TDBusinessAwayMessageScheduleKind schedule) {
	if (schedule == TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleOutsideOfOpeningHours)
		return TGStr_BusinessMessageSetup_ScheduleOutsideBusinessHours();
	if (schedule == TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleCustom)
		return TGStr_BusinessMessageSetup_ScheduleCustom();
	return TGStr_CallSettings_Always();
}

static NSString *TGBMScheduleAction(TDBusinessAwayMessageScheduleKind schedule) {
	return [NSString stringWithFormat:@"%ld", (long)schedule];
}

@interface TGBusinessMessageViewController () <TGBusinessMessageListHandler>

@property (nonatomic, assign) TGBusinessMessageKind kind;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, assign) NSInteger shortcutId;
@property (nonatomic, copy) NSString *shortcutName;
@property (nonatomic, copy) NSString *shortcutPreview;
@property (nonatomic, assign) BOOL recipientExistingChats;
@property (nonatomic, assign) BOOL recipientNewChats;
@property (nonatomic, assign) BOOL recipientContacts;
@property (nonatomic, assign) BOOL recipientNonContacts;
@property (nonatomic, copy) NSArray *recipientChatIds;
@property (nonatomic, copy) NSArray *recipientExcludedChatIds;
@property (nonatomic, assign) BOOL recipientExcludeSelected;
@property (nonatomic, assign) NSInteger inactivityDays;
@property (nonatomic, assign) TDBusinessAwayMessageScheduleKind schedule;
@property (nonatomic, assign) NSTimeInterval startDate;
@property (nonatomic, assign) NSTimeInterval endDate;
@property (nonatomic, assign) BOOL offlineOnly;
@property (nonatomic, assign) NSInteger editingDateField;
@property (nonatomic, strong) UIView *datePickerPanel;
@property (nonatomic, strong) UIDatePicker *datePicker;
@property (nonatomic, assign) BOOL shortcutsLoaded;
@property (nonatomic, strong) id shortcutsChangedObserverToken;
@property (nonatomic, strong) TGBusinessMessageListBridge *listBridge;

@end

@implementation TGBusinessMessageViewController

- (instancetype)initWithKind:(TGBusinessMessageKind)kind {
	TGBusinessMessageListBridge *listBridge = [[TGBusinessMessageListBridge alloc] init];
	self = [super initWithBridge:listBridge];
	if (!self)
		return nil;
	_listBridge = listBridge;
	listBridge.handler = self;
	_kind = kind;
	_inactivityDays = 7;
	_schedule = TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleAlways;
	return self;
}

- (void)dealloc {
	if (self.shortcutsChangedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.shortcutsChangedObserverToken];
}

- (void)viewDidLoad {
	[super viewDidLoad];
	__weak typeof(self) weakSelf = self;
	self.shortcutsChangedObserverToken = [TGQuickReplyShortcutsUpdated observeOnMainQueue:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.shortcutsLoaded = YES;
		[strongSelf resolveShortcutName];
	}];
	[self reloadModels];
}

#pragma mark - TGBusinessMessageListHandler

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGBusinessService businessSettingsWithCompletion:^(TDBusinessInfo *info, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.loadFailed = YES;
			[strongSelf reloadModels];
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGStr_Toast_CouldNotLoadBusinessSettings()
						   seconds:2
						  onCommit:nil];
			completion(nil, [NSError errorWithDomain:@"TGBusinessMessage" code:error.code userInfo:nil]);
			return;
		}
		strongSelf.loadFailed = NO;
		if (strongSelf.kind == TGBusinessMessageGreeting) {
			TDBusinessGreetingMessageSettings *greeting = info.greetingMessageSettings;
			strongSelf.enabled = greeting != nil;
			strongSelf.shortcutId = greeting.shortcutId;
			[strongSelf applyRecipients:greeting.recipients];
			NSInteger days = greeting.inactivityDays;
			strongSelf.inactivityDays = days ? days : 7;
		} else {
			TDBusinessAwayMessageSettings *away = info.awayMessageSettings;
			strongSelf.enabled = away != nil;
			strongSelf.shortcutId = away.shortcutId;
			[strongSelf applyRecipients:away.recipients];
			strongSelf.schedule = away.schedule.kind;
			TDBusinessAwayMessageScheduleCustom *custom = away.schedule.kind == TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleCustom
				? (TDBusinessAwayMessageScheduleCustom *)away.schedule
				: nil;
			strongSelf.startDate = custom.startDate;
			strongSelf.endDate = custom.endDate;
			strongSelf.offlineOnly = away.offlineOnly;
		}
		[TGBusinessService loadQuickReplyShortcuts];
		[strongSelf resolveShortcutName];
		completion(@{
			@"enabled": [strongSelf enabledModels],
			@"message": [strongSelf messageModels],
			@"recipients": [strongSelf recipientModels],
			@"schedule": [strongSelf scheduleModels],
		}, nil);
	}];
}

- (void)reloadModels {
	self.listBridge.enabledModels = [self enabledModels];
	self.listBridge.messageModels = [self messageModels];
	self.listBridge.recipientsModels = [self recipientModels];
	self.listBridge.scheduleModels = [self scheduleModels];
	[self refreshScreen];
}

- (NSArray *)enabledModels {
	NSString *title = self.kind == TGBusinessMessageGreeting
		? TGStr_BusinessMessageSetup_ToggleGreetingMessage()
		: TGStr_BusinessMessageSetup_ToggleAwayMessage();
	return @[@{
		@"identifier": @"enabled",
		@"isSwitch": @YES,
		@"isDisclosure": @NO,
		@"isValue": @NO,
		@"title": title,
		@"detail": @"",
		@"on": @(self.enabled),
	}];
}

- (NSArray *)messageModels {
	NSString *detail = self.shortcutName.length
		? [NSString stringWithFormat:@"/%@", self.shortcutName]
		: TGStr_GroupInfo_SharedMediaNone();
	NSMutableArray *models = [NSMutableArray array];
	[models addObject:@{
		@"identifier": @"message",
		@"isSwitch": @NO,
		@"isDisclosure": @YES,
		@"isValue": @NO,
		@"title": TGStr_Conversation_InputTextPlaceholder(),
		@"detail": detail,
		@"on": @NO,
	}];
	if (self.shortcutPreview.length) {
		[models addObject:@{
			@"identifier": @"message.preview",
			@"isSwitch": @NO,
			@"isDisclosure": @NO,
			@"isValue": @YES,
			@"title": self.shortcutPreview,
			@"detail": @"",
			@"on": @NO,
		}];
	}
	return models;
}

- (NSArray *)recipientModels {
	return @[
		@{
			@"identifier": @"recipients.existing",
			@"isSwitch": @YES,
			@"isDisclosure": @NO,
			@"isValue": @NO,
			@"title": TGStr_BusinessMessageSetup_Recipients_CategoryExistingChats(),
			@"detail": @"",
			@"on": @(self.recipientExistingChats),
		},
		@{
			@"identifier": @"recipients.new",
			@"isSwitch": @YES,
			@"isDisclosure": @NO,
			@"isValue": @NO,
			@"title": TGStr_BusinessMessageSetup_Recipients_CategoryNewChats(),
			@"detail": @"",
			@"on": @(self.recipientNewChats),
		},
		@{
			@"identifier": @"recipients.contacts",
			@"isSwitch": @YES,
			@"isDisclosure": @NO,
			@"isValue": @NO,
			@"title": TGStr_BusinessMessageSetup_Recipients_CategoryContacts(),
			@"detail": @"",
			@"on": @(self.recipientContacts),
		},
		@{
			@"identifier": @"recipients.non_contacts",
			@"isSwitch": @YES,
			@"isDisclosure": @NO,
			@"isValue": @NO,
			@"title": TGStr_BusinessMessageSetup_Recipients_CategoryNonContacts(),
			@"detail": @"",
			@"on": @(self.recipientNonContacts),
		},
	];
}

- (NSArray *)scheduleModels {
	NSMutableArray *models = [NSMutableArray array];
	if (self.kind == TGBusinessMessageGreeting) {
		[models addObject:@{
			@"identifier": @"inactivity",
			@"isSwitch": @NO,
			@"isDisclosure": @YES,
			@"isValue": @NO,
			@"title": TGStr_Business_InactiveFor(),
			@"detail": TGBMDayText(self.inactivityDays),
			@"on": @NO,
		}];
	} else {
		[models addObject:@{
			@"identifier": @"schedule",
			@"isSwitch": @NO,
			@"isDisclosure": @YES,
			@"isValue": @NO,
			@"title": TGStr_BusinessMessageSetup_ScheduleSectionHeader(),
			@"detail": TGBMScheduleText(self.schedule),
			@"on": @NO,
		}];
		if (self.schedule == TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleCustom) {
			[models addObject:@{
				@"identifier": @"start",
				@"isSwitch": @NO,
				@"isDisclosure": @YES,
				@"isValue": @NO,
				@"title": TGStr_BusinessMessageSetup_ScheduleStartTime(),
				@"detail": [self dateText:self.startDate],
				@"on": @NO,
			}];
			[models addObject:@{
				@"identifier": @"end",
				@"isSwitch": @NO,
				@"isDisclosure": @YES,
				@"isValue": @NO,
				@"title": TGStr_BoostGift_DateEnds(),
				@"detail": [self dateText:self.endDate],
				@"on": @NO,
			}];
		}
		[models addObject:@{
			@"identifier": @"offline",
			@"isSwitch": @YES,
			@"isDisclosure": @NO,
			@"isValue": @NO,
			@"title": TGStr_BusinessMessageSetup_SendWhenOffline(),
			@"detail": @"",
			@"on": @(self.offlineOnly),
		}];
	}
	return models;
}

- (void)selectEnabledModel:(id)model {
	// No action needed for enabled switch selection
}

- (void)setEnabledModel:(id)model on:(BOOL)on {
	self.enabled = on;
	[self reloadModels];
}

- (void)selectMessageModel:(id)model {
	NSString *identifier = model[@"identifier"];
	if ([identifier isEqualToString:@"message"]) {
		[self openMessagePicker];
	}
	// message.preview is a value row, no selection action
}

- (void)setMessageModel:(id)model on:(BOOL)on {
	// No switches in message list
}

- (void)selectRecipientsModel:(id)model {
	// Switches don't trigger selection
}

- (void)setRecipientsModel:(id)model on:(BOOL)on {
	NSString *identifier = model[@"identifier"];
	if ([identifier isEqualToString:@"recipients.existing"]) {
		self.recipientExistingChats = on;
	} else if ([identifier isEqualToString:@"recipients.new"]) {
		self.recipientNewChats = on;
	} else if ([identifier isEqualToString:@"recipients.contacts"]) {
		self.recipientContacts = on;
	} else if ([identifier isEqualToString:@"recipients.non_contacts"]) {
		self.recipientNonContacts = on;
	}
	[self reloadModels];
}

- (void)selectScheduleModel:(id)model {
	NSString *identifier = model[@"identifier"];
	if ([identifier isEqualToString:@"inactivity"]) {
		[self openInactivityPicker];
	} else if ([identifier isEqualToString:@"schedule"]) {
		[self openSchedulePicker];
	} else if ([identifier isEqualToString:@"start"]) {
		[self openDatePickerForField:0 current:self.startDate];
	} else if ([identifier isEqualToString:@"end"]) {
		[self openDatePickerForField:1 current:self.endDate];
	}
}

- (void)setScheduleModel:(id)model on:(BOOL)on {
	NSString *identifier = model[@"identifier"];
	if ([identifier isEqualToString:@"offline"]) {
		self.offlineOnly = on;
		[self reloadModels];
	}
}

- (NSString *)screenTitle {
	return self.kind == TGBusinessMessageGreeting
		? TGStr_QuickReply_TitleGreetingMessage()
		: TGStr_QuickReply_TitleAwayMessage();
}

- (NSInteger)kind {
	return self.kind;
}

- (BOOL)canSave {
	return TGFormCanSave(self.loaded, self.loadFailed, NO);
}

- (BOOL)loaded {
	return self.loaded;
}

- (BOOL)loadFailed {
	return self.loadFailed;
}

- (NSString *)enabledFooter {
	return self.kind == TGBusinessMessageGreeting
		? TGStr_BusinessMessageSetup_TextGreetingMessage()
		: TGStr_BusinessMessageSetup_TextAwayMessage();
}

- (NSString *)messageHeader {
	return self.kind == TGBusinessMessageGreeting
		? TGStr_BusinessMessageSetup_GreetingMessageSectionHeader()
		: TGStr_BusinessMessageSetup_AwayMessageSectionHeader();
}

- (NSString *)scheduleHeader {
	return self.kind == TGBusinessMessageGreeting
		? TGStr_BusinessMessageSetup_InactivitySectionHeader()
		: TGStr_BusinessMessageSetup_ScheduleSectionHeader();
}

- (void)save {
	if (!self.enabled) {
		if (self.kind == TGBusinessMessageGreeting)
			[TGBusinessService setBusinessGreetingMessage:nil completion:[self saveCompletion]];
		else
			[TGBusinessService setBusinessAwayMessage:nil completion:[self saveCompletion]];
		return;
	}
	if (!self.shortcutId) {
		[self showAlert:TGStr_Business_ChooseAMessageFirst()];
		return;
	}
	if (!self.recipientExistingChats && !self.recipientNewChats && !self.recipientContacts && !self.recipientNonContacts) {
		[self showAlert:TGStr_BusinessMessageSetup_Recipients_NoneSelected()];
		return;
	}
	if (self.kind != TGBusinessMessageGreeting && self.schedule == TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleCustom) {
		if (self.startDate <= 0 || self.endDate <= 0 || self.endDate <= self.startDate) {
			[self showAlert:TGStr_BusinessMessageSetup_ScheduleCustomRangeInvalid()];
			return;
		}
	}
	TDBusinessRecipients *recipients = [self recipientsForSave];
	if (self.kind == TGBusinessMessageGreeting) {
		TDBusinessGreetingMessageSettings *greeting = [[TDBusinessGreetingMessageSettings alloc] initWithShortcutId:(int32_t)self.shortcutId
																										 recipients:recipients
																									 inactivityDays:(int32_t)self.inactivityDays];
		[TGBusinessService setBusinessGreetingMessage:greeting completion:[self saveCompletion]];
		return;
	}
	TDBusinessAwayMessageSettings *away = [[TDBusinessAwayMessageSettings alloc] initWithShortcutId:(int32_t)self.shortcutId
																						 recipients:recipients
																						   schedule:[self scheduleForSave]
																						offlineOnly:self.offlineOnly];
	[TGBusinessService setBusinessAwayMessage:away completion:[self saveCompletion]];
}

#pragma mark - helpers

- (void)applyRecipients:(TDBusinessRecipients *)recipients {
	self.recipientExistingChats = recipients.selectExistingChats;
	self.recipientNewChats = recipients.selectNewChats;
	self.recipientContacts = recipients.selectContacts;
	self.recipientNonContacts = recipients.selectNonContacts;
	self.recipientChatIds = recipients.chatIds;
	self.recipientExcludedChatIds = recipients.excludedChatIds;
	self.recipientExcludeSelected = recipients.excludeSelected;
}

- (TDBusinessRecipients *)recipientsForSave {
	return [[TDBusinessRecipients alloc] initWithChatIds:self.recipientChatIds ?: @[]
										 excludedChatIds:self.recipientExcludedChatIds ?: @[]
									 selectExistingChats:self.recipientExistingChats
										  selectNewChats:self.recipientNewChats
										  selectContacts:self.recipientContacts
									   selectNonContacts:self.recipientNonContacts
										 excludeSelected:self.recipientExcludeSelected];
}

- (TDBusinessAwayMessageSchedule *)scheduleForSave {
	switch (self.schedule) {
		case TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleOutsideOfOpeningHours:
			return [[TDBusinessAwayMessageScheduleOutsideOfOpeningHours alloc] init];
		case TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleCustom:
			return [[TDBusinessAwayMessageScheduleCustom alloc] initWithStartDate:(int32_t)self.startDate endDate:(int32_t)self.endDate];
		case TDBusinessAwayMessageScheduleKindUnknown:
		case TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleAlways:
			return [[TDBusinessAwayMessageScheduleAlways alloc] init];
	}
}

- (void (^)(TDError *))saveCompletion {
	__weak typeof(self) weakSelf = self;
	return ^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGStr_Toast_CouldNotSaveBusinessMessage()
						   seconds:2
						  onCommit:nil];
			return;
		}
		[TGSnackbar showInView:strongSelf.navigationController.view
						  text:TGStr_PeerInfo_SavedMessagesTabTitle()
					   seconds:2
					  onCommit:nil];
		[strongSelf.navigationController popViewControllerAnimated:YES];
	};
}

- (void)showAlert:(NSString *)message {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:nil message:message
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

- (void)resolveShortcutName {
	NSArray *shortcuts = [TGBusinessService quickReplyShortcuts];
	NSString *name = nil;
	NSString *preview = nil;
	for (TDQuickReplyShortcut *shortcut in shortcuts) {
		if (shortcut.identifier == self.shortcutId) {
			name = shortcut.name;
			preview = TGQuickReplyPreview(shortcut.firstMessage);
			break;
		}
	}
	self.shortcutName = name;
	self.shortcutPreview = preview.length ? preview : nil;
	self.loaded = YES;
	[self reloadModels];
}

- (NSString *)dateText:(NSTimeInterval)stamp {
	if (stamp <= 0)
		return TGStr_BusinessMessageSetup_ScheduleTimePlaceholder();
	NSDate *date = [NSDate dateWithTimeIntervalSince1970:stamp];
	return [NSDateFormatter localizedStringFromDate:date
										  dateStyle:NSDateFormatterMediumStyle
										  timeStyle:NSDateFormatterShortStyle];
}

- (CGRect)anchorRectForRowWithIdentifier:(NSString *)identifier {
	CGRect rect = [self rectForRowWithIdentifier:identifier];
	if (CGRectIsNull(rect) || CGRectIsEmpty(rect))
		return CGRectMake(CGRectGetMidX(self.tableView.bounds), CGRectGetMidY(self.tableView.bounds), 1, 1);
	return rect;
}

- (void)openMessagePicker {
	TGQuickReplyListViewController *list = [[TGQuickReplyListViewController alloc] initWithChatId:0];
	__weak typeof(self) weakSelf = self;
	list.onPicked = ^(NSInteger shortcutId, NSString *name) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.shortcutId = shortcutId;
		strongSelf.shortcutName = name;
		[strongSelf resolveShortcutName];
	};
	if (!self.shortcutId && self.shortcutsLoaded && [TGBusinessService quickReplyShortcuts].count == 0)
		[list beginCreatingShortcutWithText:@""];
	[self.navigationController pushViewController:list animated:YES];
}

- (void)openInactivityPicker {
	NSArray *options = @[ @7, @14, @21, @28 ];
	NSMutableArray *actions = [NSMutableArray array];
	for (NSNumber *days in options) {
		TGActionSheetAction *item = [TGActionSheetAction alloc];
		item = [item initWithTitle:TGBMDayText(days.integerValue) action:[days stringValue]];
		[actions addObject:item];
	}
	TGActionSheetAction *cancel = [TGActionSheetAction alloc];
	cancel = [cancel initWithTitle:TGStr_Common_Cancel()
						action:@"cancel"
						  type:TGActionSheetActionTypeCancel];
	[actions addObject:cancel];
	__weak typeof(self) weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:nil actions:actions
				 actionBlock:^(id target, NSString *action) {
					 __strong typeof(weakSelf) strongSelf = weakSelf;
					 if (!strongSelf || [action isEqualToString:@"cancel"])
						 return;
					 strongSelf.inactivityDays = [action integerValue];
					 [strongSelf reloadModels];
				 }
					  target:self];
	[sheet tg_showFromRect:[self anchorRectForRowWithIdentifier:@"inactivity"] inView:self.tableView];
}

- (void)openSchedulePicker {
	NSArray *actions = @[
		[[TGActionSheetAction alloc] initWithTitle:TGBMScheduleText(TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleAlways)
											action:TGBMScheduleAction(TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleAlways)],
		[[TGActionSheetAction alloc] initWithTitle:TGBMScheduleText(TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleOutsideOfOpeningHours)
											action:TGBMScheduleAction(TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleOutsideOfOpeningHours)],
		[[TGActionSheetAction alloc] initWithTitle:TGBMScheduleText(TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleCustom)
											action:TGBMScheduleAction(TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleCustom)],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel()
											action:@"cancel"
											  type:TGActionSheetActionTypeCancel],
	];
	__weak typeof(self) weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:nil actions:actions
				 actionBlock:^(id target, NSString *action) {
					 __strong typeof(weakSelf) strongSelf = weakSelf;
					 if (!strongSelf || [action isEqualToString:@"cancel"])
						 return;
					 strongSelf.schedule = (TDBusinessAwayMessageScheduleKind)action.integerValue;
					 [strongSelf reloadModels];
				 }
					  target:self];
	[sheet tg_showFromRect:[self anchorRectForRowWithIdentifier:@"schedule"] inView:self.tableView];
}

- (void)openDatePickerForField:(NSInteger)field current:(NSTimeInterval)current {
	if (self.datePickerPanel)
		return;
	self.editingDateField = field;

	CGRect b = self.view.bounds;
	CGFloat panelHeight = 260;
	UIView *panel = [[UIView alloc] initWithFrame:CGRectMake(0, b.size.height, b.size.width, panelHeight)];
	panel.backgroundColor = [UIColor colorWithWhite:0.85f alpha:1.0f];
	panel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;

	UIToolbar *bar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, b.size.width, 44)];
	bar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	UIBarButtonItem *cancel = [UIBarButtonItem alloc];
	cancel = [cancel initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
										  target:self
										  action:@selector(dismissDatePicker)];
	UIBarButtonItem *space = [UIBarButtonItem alloc];
	space = [space initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace
										target:nil
										action:nil];
	UIBarButtonItem *done = [UIBarButtonItem alloc];
	done = [done initWithBarButtonSystemItem:UIBarButtonSystemItemDone
									  target:self
									  action:@selector(commitDatePicker)];
	bar.items = @[ cancel, space, done ];
	[panel addSubview:bar];

	UIDatePicker *picker = [[UIDatePicker alloc] initWithFrame:CGRectMake(0, 44, b.size.width, panelHeight - 44)];
	picker.datePickerMode = UIDatePickerModeDateAndTime;
	picker.minuteInterval = 5;
	picker.date = current > 0 ? [NSDate dateWithTimeIntervalSince1970:current]
							  : [NSDate dateWithTimeIntervalSinceNow:3600];
	picker.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[panel addSubview:picker];

	self.datePicker = picker;
	self.datePickerPanel = panel;

	[self.view addSubview:panel];
	[UIView animateWithDuration:0.25 animations:^{
		panel.frame = CGRectMake(0, b.size.height - panelHeight, b.size.width, panelHeight);
	}];
}

- (void)dismissDatePicker {
	UIView *panel = self.datePickerPanel;
	if (!panel)
		return;
	self.datePickerPanel = nil;
	self.datePicker = nil;
	CGRect gone = panel.frame;
	gone.origin.y = self.view.bounds.size.height;
	[UIView animateWithDuration:0.25 animations:^{
		panel.frame = gone;
	} completion:^(BOOL finished) {
		[panel removeFromSuperview];
	}];
}

- (void)commitDatePicker {
	NSDate *when = self.datePicker.date;
	NSInteger field = self.editingDateField;
	[self dismissDatePicker];
	if (!when)
		return;
	if (field == 0)
		self.startDate = [when timeIntervalSince1970];
	else
		self.endDate = [when timeIntervalSince1970];
	[self reloadModels];
}

@end
#import "TGBusinessMessageViewController.h"
#import "TGBusinessMessageScreen.h"
#import "TGFormSaveState.h"
#import "TDError.h"
#import "TGTableRow.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGBusinessService.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGQuickReplyListViewController.h"
#import "TGMessagesDerivation.h"
#import "TGClient+Messages.h"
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

@interface TGBusinessMessageViewController () <TGBusinessMessageScreenSource, UIActionSheetDelegate>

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

@end

@implementation TGBusinessMessageViewController

- (instancetype)initWithKind:(TGBusinessMessageKind)kind {
	__block __weak TGBusinessMessageViewController *source = nil;
	self = [super initWithBuilder:^{ return TGBusinessMessageScreenBuild(source); } style:TGBusinessMessageScreenStyle()];
	if (!self)
		return nil;
	source = self;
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
	self.shortcutsChangedObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGQuickReplyShortcutsUpdatedNotification
					object:nil
					 queue:[NSOperationQueue mainQueue]
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					strongSelf.shortcutsLoaded = YES;
					[strongSelf resolveShortcutName];
				}];
	[self reload];
}

- (NSString *)screenTitle {
	return self.kind == TGBusinessMessageGreeting
		? TGStr_QuickReply_TitleGreetingMessage()
		: TGStr_QuickReply_TitleAwayMessage();
}

- (BOOL)canSave {
	return TGFormCanSave(self.loaded, self.loadFailed, NO);
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[TGBusinessService businessSettingsWithCompletion:^(TDBusinessInfo *info, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.loadFailed = YES;
			[strongSelf refreshScreen];
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGStr_Toast_CouldNotLoadBusinessSettings()
						   seconds:2
						  onCommit:nil];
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
	}];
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
	[self refreshScreen];
}

#pragma mark - save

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

- (void)applyRecipients:(TDBusinessRecipients *)recipients {
	self.recipientExistingChats = recipients.selectExistingChats;
	self.recipientNewChats = recipients.selectNewChats;
	self.recipientContacts = recipients.selectContacts;
	self.recipientNonContacts = recipients.selectNonContacts;
	self.recipientChatIds = recipients.chatIds ?: @[];
	self.recipientExcludedChatIds = recipients.excludedChatIds ?: @[];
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
		default:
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

#pragma mark - rows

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

- (NSArray *)enabledRows {
	__weak typeof(self) weakSelf = self;
	NSString *title = self.kind == TGBusinessMessageGreeting
		? TGStr_BusinessMessageSetup_ToggleGreetingMessage()
		: TGStr_BusinessMessageSetup_ToggleAwayMessage();
	return @[ [TGTableRow switchRowWithIdentifier:@"enabled"
											title:title
											   on:self.enabled
										  changed:^(BOOL on) { weakSelf.enabled = on; }] ];
}

- (NSArray *)messageRows {
	__weak typeof(self) weakSelf = self;
	NSString *detail = self.shortcutName.length
		? [NSString stringWithFormat:@"/%@", self.shortcutName]
		: TGStr_GroupInfo_SharedMediaNone();
	NSMutableArray *rows = [NSMutableArray array];
	[rows addObject:[TGTableRow disclosureRowWithIdentifier:@"message"
													  title:TGStr_Conversation_InputTextPlaceholder()
													 detail:detail
													 action:^{ [weakSelf openMessagePicker]; }]];
	if (self.shortcutPreview.length)
		[rows addObject:[TGTableRow valueRowWithIdentifier:@"message.preview"
													 title:self.shortcutPreview
													detail:@""
												  copyable:NO]];
	return rows;
}

- (NSArray *)recipientRows {
	__weak typeof(self) weakSelf = self;
	return @[
		[TGTableRow switchRowWithIdentifier:@"recipients.existing"
									  title:TGStr_BusinessMessageSetup_Recipients_CategoryExistingChats()
										 on:self.recipientExistingChats
									changed:^(BOOL on) { weakSelf.recipientExistingChats = on; }],
		[TGTableRow switchRowWithIdentifier:@"recipients.new"
									  title:TGStr_BusinessMessageSetup_Recipients_CategoryNewChats()
										 on:self.recipientNewChats
									changed:^(BOOL on) { weakSelf.recipientNewChats = on; }],
		[TGTableRow switchRowWithIdentifier:@"recipients.contacts"
									  title:TGStr_BusinessMessageSetup_Recipients_CategoryContacts()
										 on:self.recipientContacts
									changed:^(BOOL on) { weakSelf.recipientContacts = on; }],
		[TGTableRow switchRowWithIdentifier:@"recipients.non_contacts"
									  title:TGStr_BusinessMessageSetup_Recipients_CategoryNonContacts()
										 on:self.recipientNonContacts
									changed:^(BOOL on) { weakSelf.recipientNonContacts = on; }],
	];
}

- (NSArray *)scheduleRows {
	__weak typeof(self) weakSelf = self;
	if (self.kind == TGBusinessMessageGreeting) {
		return @[ [TGTableRow disclosureRowWithIdentifier:@"inactivity"
													title:TGStr_Business_InactiveFor()
												   detail:TGBMDayText(self.inactivityDays)
												   action:^{ [weakSelf openInactivityPicker]; }] ];
	}
	NSMutableArray *rows = [NSMutableArray array];
	[rows addObject:[TGTableRow disclosureRowWithIdentifier:@"schedule"
													  title:TGStr_BusinessMessageSetup_ScheduleSectionHeader()
													 detail:TGBMScheduleText(self.schedule)
													 action:^{ [weakSelf openSchedulePicker]; }]];
	if (self.schedule == TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleCustom) {
		[rows addObject:[TGTableRow disclosureRowWithIdentifier:@"start"
														  title:TGStr_BusinessMessageSetup_ScheduleStartTime()
														 detail:[self dateText:self.startDate]
														 action:^{ [weakSelf openDatePickerForField:0 current:weakSelf.startDate]; }]];
		[rows addObject:[TGTableRow disclosureRowWithIdentifier:@"end"
														  title:TGStr_BoostGift_DateEnds()
														 detail:[self dateText:self.endDate]
														 action:^{ [weakSelf openDatePickerForField:1 current:weakSelf.endDate]; }]];
	}
	[rows addObject:[TGTableRow switchRowWithIdentifier:@"offline"
												  title:TGStr_BusinessMessageSetup_SendWhenOffline()
													 on:self.offlineOnly
												changed:^(BOOL on) { weakSelf.offlineOnly = on; }]];
	return rows;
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
						 [strongSelf refreshScreen];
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
						 [strongSelf refreshScreen];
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
	[self refreshScreen];
}

@end

#import "TGBusinessMessageViewController.h"
#import "TGBusinessMessageContent.h"
#import "TGDateUtils.h"
#import "TGBusinessMessageBridge.h"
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

@interface TGBusinessMessageViewController () <TGBusinessMessageBridge>

@property (nonatomic, assign) TGBusinessMessageKind kind;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, assign) NSInteger shortcutId;
@property (nonatomic, copy) NSString *shortcutName;
@property (nonatomic, copy) NSString *previewText;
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
	self = [super init];
	if (self) {
		_kind = kind;
		_inactivityDays = 7;
		_schedule = TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleAlways;
		self.bridge = self;
	}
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
}

- (TGBusinessMessageContent *)content {
	return [[TGBusinessMessageContent alloc] init];
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGBusinessService businessSettingsWithCompletion:^(TDBusinessInfo *info, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.loadFailed = YES;
			completion([NSError errorWithDomain:@"TGBusinessMessageViewController" code:0 userInfo:nil]);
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
		completion(nil);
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
	self.previewText = preview.length ? preview : nil;
	self.loaded = YES;
	[self refreshScreen];
}

- (NSString *)screenTitle {
	return self.kind == TGBusinessMessageGreeting
		? TGStr_QuickReply_TitleGreetingMessage()
		: TGStr_QuickReply_TitleAwayMessage();
}

- (BOOL)saveEnabled {
	return TGFormCanSave(self.loaded, self.loadFailed, NO);
}

- (NSString *)enabledTitle {
	return self.kind == TGBusinessMessageGreeting
		? TGStr_BusinessMessageSetup_ToggleGreetingMessage()
		: TGStr_BusinessMessageSetup_ToggleAwayMessage();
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

- (NSString *)shortcutDetail {
	return self.shortcutName.length
		? [NSString stringWithFormat:@"/%@", self.shortcutName]
		: TGStr_GroupInfo_SharedMediaNone();
}

- (BOOL)hasPreview {
	return self.previewText.length > 0;
}

- (NSString *)shortcutPreview {
	return self.previewText ?: @"";
}

- (NSString *)scheduleHeader {
	return self.kind == TGBusinessMessageGreeting
		? TGStr_BusinessMessageSetup_InactivitySectionHeader()
		: TGStr_BusinessMessageSetup_ScheduleSectionHeader();
}

- (BOOL)isGreeting {
	return self.kind == TGBusinessMessageGreeting;
}

- (BOOL)isAway {
	return self.kind == TGBusinessMessageAway;
}

- (NSString *)inactivityText {
	return TGBMDayText(self.inactivityDays);
}

- (NSString *)scheduleText {
	return TGBMScheduleText(self.schedule);
}

- (BOOL)isCustomSchedule {
	return self.kind == TGBusinessMessageAway
		&& self.schedule == TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleCustom;
}

- (NSString *)startDateText {
	return [self dateText:self.startDate];
}

- (NSString *)endDateText {
	return [self dateText:self.endDate];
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

- (NSString *)dateText:(NSTimeInterval)stamp {
	if (stamp <= 0)
		return TGStr_BusinessMessageSetup_ScheduleTimePlaceholder();
	NSDate *date = [NSDate dateWithTimeIntervalSince1970:stamp];
	return [TGDateUtils localizedStringFromDate:date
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

- (void)openStartDatePicker {
	[self openDatePickerForField:0 current:self.startDate];
}

- (void)openEndDatePicker {
	[self openDatePickerForField:1 current:self.endDate];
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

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

static NSString *TGBMDayText(NSInteger days) {
	return TGStr_MessageTimer_Days(days);
}

static NSString *TGBMScheduleText(NSString *schedule) {
	if ([schedule isEqualToString:@"outsideHours"])
		return TGStr_BusinessMessageSetup_ScheduleOutsideBusinessHours();
	if ([schedule isEqualToString:@"custom"])
		return TGStr_BusinessMessageSetup_ScheduleCustom();
	return TGStr_CallSettings_Always();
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
@property (nonatomic, copy) NSString *schedule;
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
	_schedule = @"always";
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
	[TGBusinessService businessSettingsWithCompletion:^(NSDictionary *settings, TDError *error) {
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
		NSDictionary *entry = strongSelf.kind == TGBusinessMessageGreeting
			? settings[@"greeting"]
			: settings[@"away"];
		if (![entry isKindOfClass:NSDictionary.class])
			entry = @{};
		strongSelf.loadFailed = NO;
		strongSelf.enabled = [entry[@"enabled"] boolValue];
		strongSelf.shortcutId = [entry[@"shortcutId"] integerValue];
		NSDictionary *recipients = entry[@"recipients"];
		strongSelf.recipientExistingChats = [recipients[@"existingChats"] boolValue];
		strongSelf.recipientNewChats = [recipients[@"newChats"] boolValue];
		strongSelf.recipientContacts = [recipients[@"contacts"] boolValue];
		strongSelf.recipientNonContacts = [recipients[@"nonContacts"] boolValue];
		strongSelf.recipientChatIds = [recipients[@"chatIds"] isKindOfClass:NSArray.class] ? recipients[@"chatIds"] : @[];
		strongSelf.recipientExcludedChatIds = [recipients[@"excludedChatIds"] isKindOfClass:NSArray.class] ? recipients[@"excludedChatIds"] : @[];
		strongSelf.recipientExcludeSelected = [recipients[@"excludeSelected"] boolValue];
		if (strongSelf.kind == TGBusinessMessageGreeting) {
			NSInteger days = [entry[@"inactivityDays"] integerValue];
			strongSelf.inactivityDays = days ? days : 7;
		} else {
			strongSelf.schedule = [entry[@"schedule"] isKindOfClass:NSString.class]
				? entry[@"schedule"]
				: @"always";
			strongSelf.startDate = [entry[@"startDate"] doubleValue];
			strongSelf.endDate = [entry[@"endDate"] doubleValue];
			strongSelf.offlineOnly = [entry[@"offlineOnly"] boolValue];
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
		[self commitWithSettings:nil];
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
	if (self.kind != TGBusinessMessageGreeting && [self.schedule isEqualToString:@"custom"]) {
		if (self.startDate <= 0 || self.endDate <= 0 || self.endDate <= self.startDate) {
			[self showAlert:TGStr_BusinessMessageSetup_ScheduleCustomRangeInvalid()];
			return;
		}
	}
	NSDictionary *recipients = @{
		@"existingChats" : @(self.recipientExistingChats),
		@"newChats" : @(self.recipientNewChats),
		@"contacts" : @(self.recipientContacts),
		@"nonContacts" : @(self.recipientNonContacts),
		@"chatIds" : self.recipientChatIds ?: @[],
		@"excludedChatIds" : self.recipientExcludedChatIds ?: @[],
		@"excludeSelected" : @(self.recipientExcludeSelected),
	};
	NSMutableDictionary *settings = [NSMutableDictionary dictionaryWithDictionary:@{
		@"shortcutId" : @(self.shortcutId),
		@"recipients" : recipients,
	}];
	if (self.kind == TGBusinessMessageGreeting) {
		settings[@"inactivityDays"] = @(self.inactivityDays);
	} else {
		settings[@"schedule"] = self.schedule;
		settings[@"startDate"] = @((long long)self.startDate);
		settings[@"endDate"] = @((long long)self.endDate);
		settings[@"offlineOnly"] = @(self.offlineOnly);
	}
	[self commitWithSettings:settings];
}

- (void)commitWithSettings:(NSDictionary *)settings {
	__weak typeof(self) weakSelf = self;
	void (^completion)(TDError *) = ^(TDError *error) {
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
	if (self.kind == TGBusinessMessageGreeting)
		[TGBusinessService setBusinessGreetingMessage:settings completion:completion];
	else
		[TGBusinessService setBusinessAwayMessage:settings completion:completion];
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
	if ([self.schedule isEqualToString:@"custom"]) {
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
		[[TGActionSheetAction alloc] initWithTitle:TGBMScheduleText(@"always") action:@"always"],
		[[TGActionSheetAction alloc] initWithTitle:TGBMScheduleText(@"outsideHours") action:@"outsideHours"],
		[[TGActionSheetAction alloc] initWithTitle:TGBMScheduleText(@"custom") action:@"custom"],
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
						 strongSelf.schedule = action;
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

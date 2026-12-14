#import "TGFormSaveState.h"
#import "TGBusinessOpeningHoursViewController.h"
#import "TGBusinessOpeningHoursListBridge.h"
#import "TGBusinessOpeningHoursModels.h"
#import "TGBusinessHoursRowModel.h"
#import "TDError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGBusinessService.h"
#import "TGTheme.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGTimeZonePickerViewController.h"
#import "TGBusinessOpeningDay.h"
#import "TDLib.h"

static NSString *TGOHDayName(NSInteger day) {
	static NSArray *names = nil;
	if (!names)
		names = @[
			TGStr_Weekday_Monday(),
			TGStr_Weekday_Tuesday(),
			TGStr_Weekday_Wednesday(),
			TGStr_Weekday_Thursday(),
			TGStr_Weekday_Friday(),
			TGStr_Weekday_Saturday(),
			TGStr_Weekday_Sunday(),
		];
	if (day < 0 || day >= (NSInteger)names.count)
		return @"";
	return names[(NSUInteger)day];
}

static NSString *TGOHTimeText(NSInteger minute) {
	NSInteger clamped = MAX(0, MIN(minute, 24 * 60));
	NSInteger hour = clamped / 60;
	NSInteger min = clamped % 60;
	return [NSString stringWithFormat:@"%02ld:%02ld", (long)hour, (long)min];
}

@interface TGBusinessOpeningHoursViewController () <TGBusinessOpeningHoursListHandler>

@property (nonatomic, strong) TGBusinessOpeningHoursListBridge *list;
@property (nonatomic, strong) NSMutableArray<TGBusinessOpeningDay *> *days;
@property (nonatomic, copy) NSString *timeZoneId;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saveFailed;
@property (nonatomic, assign) BOOL readOnly;
@property (nonatomic, assign) BOOL saving;
@property (nonatomic, assign) BOOL endInvalid;
@property (nonatomic, assign) NSInteger expandedDay;
@property (nonatomic, assign) NSInteger expandedField;

@end

@implementation TGBusinessOpeningHoursViewController

- (instancetype)init {
	TGBusinessOpeningHoursListBridge *list = [[TGBusinessOpeningHoursListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		_days = [TGBusinessOpeningDay weekFromOpeningHours:nil];
		_expandedDay = -1;
		_expandedField = -1;
		self.list.models = [self buildRowModels];
	}
	return self;
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (NSArray *)buildRowModels {
	NSMutableArray *models = [NSMutableArray array];
	for (NSInteger index = 0; index < (NSInteger)self.days.count; index++) {
		TGBusinessOpeningDay *day = self.days[(NSUInteger)index];
		BOOL open = day.open;
		NSInteger extraIntervals = day.intervalCount > 1 ? day.intervalCount - 1 : 0;
		NSString *rangeText = open
			? [NSString stringWithFormat:@"%@ – %@", TGOHTimeText(day.startMinute), TGOHTimeText(day.endMinute)]
			: TGStr_BusinessHoursSetup_DayClosed();
		if (open && extraIntervals > 0)
			rangeText = [NSString stringWithFormat:@"%@ (+%ld)", rangeText, (long)extraIntervals];
		BOOL interactive = open && !self.readOnly;
		[models addObject:[TGBusinessHoursRowModel dayWithIndex:index title:TGOHDayName(index) detail:rangeText open:open interactive:interactive]];
		if (!interactive || index != self.expandedDay)
			continue;
		for (NSInteger field = 0; field < 2; field++) {
			NSInteger minute = field == 0 ? day.startMinute : day.endMinute;
			NSString *title = field == 0 ? TGStr_BusinessHoursSetup_DayIntervalStart() : TGStr_BusinessHoursSetup_DayIntervalEnd();
			[models addObject:[TGBusinessHoursRowModel fieldWithDay:index field:field title:title detail:TGOHTimeText(minute) minute:minute]];
			if (self.expandedField != field)
				continue;
			[models addObject:[TGBusinessHoursRowModel pickerWithDay:index field:field minute:minute]];
		}
	}
	return models;
}

- (void)reloadModels {
	self.saveFailed = NO;
	self.list.models = [self buildRowModels];
	[self refreshScreen];
}

- (void)loadModelsWithCompletion:(void (^)(TGBusinessOpeningHoursModels *container, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGBusinessService businessSettingsWithCompletion:^(TDBusinessInfo *info, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.loadFailed = YES;
			TGBusinessOpeningHoursModels *container = [[TGBusinessOpeningHoursModels alloc] init];
			container.models = @[];
			completion(container, [NSError errorWithDomain:@"TGBusinessOpeningHours" code:error.code userInfo:nil]);
			return;
		}
		TDBusinessOpeningHours *hours = info.openingHours;
		strongSelf.days = [TGBusinessOpeningDay weekFromOpeningHours:hours];
		strongSelf.timeZoneId = hours.timeZoneId.length ? hours.timeZoneId : [[NSTimeZone localTimeZone] name];
		strongSelf.readOnly = [TGBusinessOpeningDay weekHasComplexSchedule:strongSelf.days];
		strongSelf.loaded = YES;
		TGBusinessOpeningHoursModels *container = [[TGBusinessOpeningHoursModels alloc] init];
		container.models = [strongSelf buildRowModels];
		completion(container, nil);
		if (strongSelf.readOnly)
			[strongSelf showAlert:TGStr_BusinessHoursSetup_TooComplexToEdit()];
	}];
}

- (NSString *)footerText {
	if (self.loadFailed)
		return TGStr_Toast_CouldNotLoadBusinessSettings();
	if (self.saveFailed)
		return TGStr_Toast_CouldNotSaveOpeningHours();
	return self.readOnly ? TGStr_BusinessHoursSetup_TooComplexToEdit() : TGStr_Business_OpeningHoursInfo();
}

- (BOOL)formFailed {
	return self.loadFailed || self.saveFailed;
}

- (BOOL)editable {
	return !self.readOnly;
}

- (BOOL)saveEnabled {
	return !self.saving && TGFormCanSave(self.loaded, self.loadFailed, self.readOnly);
}

- (void)selectModel:(TGBusinessHoursRowModel *)model {
	if (model.isDay) {
		[self toggleExpandedDay:model.dayIndex];
		return;
	}
	if (model.isField)
		[self toggleExpandedField:model.field day:model.dayIndex];
}

- (void)setModel:(TGBusinessHoursRowModel *)model on:(BOOL)on {
	[self setDay:model.dayIndex open:on];
}

- (void)changeModel:(TGBusinessHoursRowModel *)model value:(NSInteger)value {
	[self setDay:model.dayIndex field:model.field minute:value];
}

- (void)toggleExpandedDay:(NSInteger)day {
	self.expandedDay = self.expandedDay == day ? -1 : day;
	self.expandedField = -1;
	self.endInvalid = NO;
	[self reloadModels];
}

- (void)toggleExpandedField:(NSInteger)field day:(NSInteger)day {
	self.expandedField = self.expandedDay == day && self.expandedField == field ? -1 : field;
	self.expandedDay = day;
	self.endInvalid = NO;
	[self reloadModels];
}

- (void)setDay:(NSInteger)day open:(BOOL)open {
	TGBusinessOpeningDay *entry = self.days[(NSUInteger)day];
	entry.open = open;
	if (!open && self.expandedDay == day) {
		self.expandedDay = -1;
		self.expandedField = -1;
	}
	[self reloadModels];
}

- (void)setDay:(NSInteger)day field:(NSInteger)field minute:(NSInteger)minute {
	TGBusinessOpeningDay *entry = self.days[(NSUInteger)day];
	if (field == 0) {
		entry.startMinute = minute;
		if (entry.endMinute <= minute)
			entry.endMinute = MIN(minute + 60, 24 * 60);
		[self reloadModels];
		return;
	}
	if (minute <= entry.startMinute) {
		if (!self.endInvalid) {
			self.endInvalid = YES;
			[self showAlert:TGStr_BusinessHoursSetup_OvernightNotSupported()];
		}
		return;
	}
	self.endInvalid = NO;
	entry.endMinute = minute;
	[self reloadModels];
}

- (void)openTimeZonePicker {
	TGTimeZonePickerViewController *picker = [[TGTimeZonePickerViewController alloc] initWithSelectedTimeZoneId:self.timeZoneId];
	__weak typeof(self) weakSelf = self;
	picker.onPick = ^(id<TGTimeZonePickerItem> item) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.timeZoneId = item.zoneId;
		[strongSelf refreshScreen];
	};
	[self.navigationController pushViewController:picker animated:YES];
}

- (void)save {
	if (![self saveEnabled])
		return;
	self.saving = YES;
	[self refreshScreen];
	__weak typeof(self) weakSelf = self;
	TDBusinessOpeningHours *hours = [TGBusinessOpeningDay openingHoursFromWeek:self.days timeZoneId:self.timeZoneId];
	[TGBusinessService setBusinessOpeningHours:hours completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.saving = NO;
		if (error != nil) {
			strongSelf.saveFailed = YES;
			[strongSelf refreshScreen];
			return;
		}
		[TGSnackbar showInView:strongSelf.navigationController.view
						  text:TGStr_Toast_OpeningHoursSaved()
					   seconds:2
					  onCommit:nil];
		[strongSelf.navigationController popViewControllerAnimated:YES];
	}];
}

- (void)showAlert:(NSString *)message {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:nil
						 message:message
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

@end

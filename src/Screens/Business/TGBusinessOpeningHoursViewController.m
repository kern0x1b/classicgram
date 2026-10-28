#import "TGFormSaveState.h"
#import "TGBusinessOpeningHoursViewController.h"
#import "TGBusinessOpeningHoursScreen.h"
#import "TDError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGBusinessService.h"
#import "TGTheme.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGTableRow.h"
#import "TGTableTimePickerData.h"
#import "TGTimeZonePickerViewController.h"

static const CGFloat kTGOHPickerHeight = 216;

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

@interface TGBusinessOpeningHoursViewController () <TGBusinessOpeningHoursScreenSource>

@property (nonatomic, strong) NSMutableArray *days;
@property (nonatomic, copy) NSString *timeZoneId;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL readOnly;
@property (nonatomic, assign) BOOL saving;
@property (nonatomic, assign) BOOL endInvalid;
@property (nonatomic, assign) NSInteger expandedDay;
@property (nonatomic, assign) NSInteger expandedField;

@end

@implementation TGBusinessOpeningHoursViewController

- (instancetype)init {
	__block __weak TGBusinessOpeningHoursViewController *source = nil;
	self = [super initWithBuilder:^{ return TGBusinessOpeningHoursScreenBuild(source); } style:TGBusinessOpeningHoursScreenStyle()];
	if (self) {
		source = self;
		_days = [NSMutableArray array];
		for (NSInteger i = 0; i < 7; i++)
			[_days addObject:[NSMutableDictionary dictionaryWithDictionary:@{
				@"open" : @NO,
				@"startMinute" : @(9 * 60),
				@"endMinute" : @(18 * 60),
			}]];
		_expandedDay = -1;
		_expandedField = -1;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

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
		NSDictionary *hours = settings[@"hours"];
		NSArray *loadedDays = hours[@"days"];
		if ([loadedDays isKindOfClass:NSArray.class] && loadedDays.count == 7) {
			NSMutableArray *days = [NSMutableArray arrayWithCapacity:7];
			for (NSDictionary *day in loadedDays)
				[days addObject:[day mutableCopy]];
			strongSelf.days = days;
		}
		strongSelf.timeZoneId = [hours[@"timeZoneId"] length] ? hours[@"timeZoneId"] : [[NSTimeZone localTimeZone] name];
		strongSelf.readOnly = [hours[@"hasComplexSchedule"] boolValue];
		strongSelf.loaded = YES;
		[strongSelf refreshScreen];
		if (strongSelf.readOnly)
			[strongSelf showAlert:TGStr_BusinessHoursSetup_TooComplexToEdit()];
	}];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (BOOL)canSave {
	return !self.saving && TGFormCanSave(self.loaded, self.loadFailed, self.readOnly);
}

- (NSString *)footerText {
	if (self.readOnly)
		return TGStr_BusinessHoursSetup_TooComplexToEdit();
	return TGStr_Business_OpeningHoursInfo();
}

- (NSArray *)zoneRows {
	__weak typeof(self) weakSelf = self;
	TGTableRow *zone = [TGTableRow valueRowWithIdentifier:@"time_zone" title:TGStr_BusinessHoursSetup_TimeZone()
												   detail:self.timeZoneId copyable:NO];
	zone.disclosed = !self.readOnly;
	if (!self.readOnly)
		zone = [zone tappedWith:^{ [weakSelf openTimeZonePicker]; }];
	return @[ zone ];
}

- (NSArray *)dayRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSInteger index = 0; index < (NSInteger)self.days.count; index++) {
		NSMutableDictionary *day = self.days[(NSUInteger)index];
		BOOL open = [day[@"open"] boolValue];
		NSInteger startMinute = [day[@"startMinute"] integerValue];
		NSInteger endMinute = [day[@"endMinute"] integerValue];
		NSInteger extraIntervals = [day[@"intervals"] isKindOfClass:NSArray.class]
			? (NSInteger)[day[@"intervals"] count] - 1
			: 0;
		NSString *rangeText = open
			? [NSString stringWithFormat:@"%@ – %@", TGOHTimeText(startMinute), TGOHTimeText(endMinute)]
			: TGStr_BusinessHoursSetup_DayClosed();
		if (open && extraIntervals > 0)
			rangeText = [NSString stringWithFormat:@"%@ (+%ld)", rangeText, (long)extraIntervals];

		BOOL interactive = open && !self.readOnly;
		TGTableRow *dayRow = [TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"day_%ld", (long)index]
														   title:TGOHDayName(index)
															  on:open
														 changed:^(BOOL on) { [weakSelf setDay:index open:on]; }];
		dayRow.detail = rangeText;
		dayRow = [dayRow disabledWhen:self.readOnly];
		if (interactive)
			dayRow = [dayRow tappedWith:^{ [weakSelf toggleExpandedDay:index]; }];
		[rows addObject:dayRow];

		if (!interactive || index != self.expandedDay)
			continue;
		for (NSInteger field = 0; field < 2; field++) {
			NSInteger minute = field == 0 ? startMinute : endMinute;
			NSString *fieldIdentifier = [NSString stringWithFormat:@"%@_%ld", field == 0 ? @"opens" : @"closes", (long)index];
			TGTableRow *fieldRow = [TGTableRow valueRowWithIdentifier:fieldIdentifier
																title:field == 0 ? TGStr_BusinessHoursSetup_DayIntervalStart() : TGStr_BusinessHoursSetup_DayIntervalEnd()
															   detail:TGOHTimeText(minute)
															 copyable:NO];
			fieldRow.disclosed = YES;
			fieldRow = [fieldRow tappedWith:^{ [weakSelf toggleExpandedField:field day:index]; }];
			[rows addObject:fieldRow];
			if (self.expandedField != field)
				continue;
			[rows addObject:[TGTableRow componentRowWithIdentifier:[fieldIdentifier stringByAppendingString:@"_picker"]
															height:kTGOHPickerHeight
															  data:[TGTableTimePickerData dataWithMinute:minute changed:^(NSInteger picked) {
																  [weakSelf setDay:index field:field minute:picked];
															  }]]];
		}
	}
	return rows;
}

- (void)toggleExpandedDay:(NSInteger)day {
	self.expandedDay = self.expandedDay == day ? -1 : day;
	self.expandedField = -1;
	self.endInvalid = NO;
	[self refreshScreen];
}

- (void)toggleExpandedField:(NSInteger)field day:(NSInteger)day {
	self.expandedField = self.expandedDay == day && self.expandedField == field ? -1 : field;
	self.expandedDay = day;
	self.endInvalid = NO;
	[self refreshScreen];
}

- (void)setDay:(NSInteger)day open:(BOOL)open {
	NSMutableDictionary *entry = self.days[(NSUInteger)day];
	entry[@"open"] = @(open);
	if (!open && self.expandedDay == day) {
		self.expandedDay = -1;
		self.expandedField = -1;
	}
	[self refreshScreen];
}

- (void)setDay:(NSInteger)day field:(NSInteger)field minute:(NSInteger)minute {
	NSMutableDictionary *entry = self.days[(NSUInteger)day];
	if (field == 0) {
		entry[@"startMinute"] = @(minute);
		if ([entry[@"endMinute"] integerValue] <= minute)
			entry[@"endMinute"] = @(MIN(minute + 60, 24 * 60));
		[self refreshScreen];
		return;
	}
	if (minute <= [entry[@"startMinute"] integerValue]) {
		if (!self.endInvalid) {
			self.endInvalid = YES;
			[self showAlert:TGStr_BusinessHoursSetup_OvernightNotSupported()];
		}
		return;
	}
	self.endInvalid = NO;
	entry[@"endMinute"] = @(minute);
	[self refreshScreen];
}

- (void)openTimeZonePicker {
	TGTimeZonePickerViewController *picker = [[TGTimeZonePickerViewController alloc] init];
	picker.selectedTimeZoneId = self.timeZoneId;
	__weak typeof(self) weakSelf = self;
	picker.onPicked = ^(NSString *timeZoneId) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.timeZoneId = timeZoneId;
		[strongSelf refreshScreen];
	};
	[self.navigationController pushViewController:picker animated:YES];
}

- (void)save {
	if (!self.canSave)
		return;
	self.saving = YES;
	[self refreshScreen];
	__weak typeof(self) weakSelf = self;
	[TGBusinessService setBusinessOpeningHoursTimeZoneId:self.timeZoneId days:self.days completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.saving = NO;
		if (error != nil) {
			[strongSelf refreshScreen];
			[strongSelf showAlert:TGStr_Toast_CouldNotSaveOpeningHours()];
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

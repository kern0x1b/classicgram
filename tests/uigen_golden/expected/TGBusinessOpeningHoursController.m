#import "TGBusinessOpeningHoursController.h"
#import "TGBusinessOpeningHoursContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableTimePickerData.h"

@interface TGBusinessOpeningHoursController ()

@property (nonatomic, strong) id<TGBusinessOpeningHoursBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGBusinessOpeningHoursController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGBusinessOpeningHoursBridge>)bridge {
	__block __weak TGBusinessOpeningHoursController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TGTableStyleGrouped];
	if (!self)
		return nil;
	controller = self;
	self.ownedBridge = bridge;
	self.bridge = bridge;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	if (self.bridge == nil)
		[NSException raise:NSInternalInconsistencyException format:@"%@ has no bridge: pass one to initWithBridge:, or set bridge in init", NSStringFromClass([self class])];
	[self loadContent];
}

- (BOOL)canSave {
	return !self.saving && self.loaded && !self.loadFailed;
}

- (void)loadContent {
	__weak TGBusinessOpeningHoursController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGBusinessOpeningHoursController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.loadFailed = YES;
			[strongSelf refreshScreen];
			return;
		}
		strongSelf.loaded = YES;
		[strongSelf refreshScreen];
	}];
}

- (TGTableScreen *)buildScreen {
	TGBusinessOpeningHoursContent *content = [self.bridge content];
	BOOL editable = [self.bridge editable];
	NSString *footerText = [self.bridge footerText];
	BOOL readOnly = [self.bridge readOnly];
	BOOL saveEnabled = [self.bridge saveEnabled];
	NSString *timeZoneId = [self.bridge timeZoneId];
	__weak TGBusinessOpeningHoursController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Business_OpeningHours() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Save();
	rightBarItem.action = ^{ [weakSelf.bridge save]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = saveEnabled;
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	if (editable) [section1 addRow:[TGTableRow disclosureRowWithIdentifier:@"section1_row1" title:TGStr_BusinessHoursSetup_TimeZone() detail:timeZoneId action:^{ [weakSelf.bridge openTimeZonePicker]; [weakSelf refreshScreen]; }]];
	if (readOnly) [section1 addRow:[TGTableRow valueRowWithIdentifier:@"section1_row2" title:TGStr_BusinessHoursSetup_TimeZone() detail:timeZoneId copyable:NO]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:footerText];
	for (id<TGBusinessOpeningHoursItem> item in content.days) {
	    if (item.interactive) [section2 addRow:[[[[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title on:item.open changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }] withDetail:item.detail] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] enabledWhen:editable]];
	    if (item.plainDay) [section2 addRow:[[[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title on:item.open changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }] withDetail:item.detail] enabledWhen:editable]];
	    if (item.isField) [section2 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isPicker) [section2 addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] height:216 data:[TGTableTimePickerData dataWithMinute:item.minute changed:^(NSInteger value) { [weakSelf.bridge changeItem:item value:value]; }]]];
	}
	[screen addSection:section2];
	return screen;
}

@end

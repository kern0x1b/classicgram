#import "TGBusinessMessageController.h"
#import "TGBusinessMessageContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGBusinessMessageController ()

@property (nonatomic, strong) id<TGBusinessMessageBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGBusinessMessageController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGBusinessMessageBridge>)bridge {
	__block __weak TGBusinessMessageController *controller = nil;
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
	__weak TGBusinessMessageController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGBusinessMessageController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.loadFailed = YES;
			[strongSelf refreshScreen];
			[[TGTableKit environment] presentToastText:TGStr_Toast_CouldNotLoadBusinessSettings() inView:strongSelf.navigationController.view];
			return;
		}
		strongSelf.loaded = YES;
		[strongSelf refreshScreen];
	}];
}

- (TGTableScreen *)buildScreen {
	TGBusinessMessageContent *content = [self.bridge content];
	BOOL enabled = [self.bridge enabled];
	NSString *enabledFooter = [self.bridge enabledFooter];
	NSString *enabledTitle = [self.bridge enabledTitle];
	NSString *endDateText = [self.bridge endDateText];
	BOOL hasPreview = [self.bridge hasPreview];
	NSString *inactivityText = [self.bridge inactivityText];
	BOOL isAway = [self.bridge isAway];
	BOOL isCustomSchedule = [self.bridge isCustomSchedule];
	BOOL isGreeting = [self.bridge isGreeting];
	NSString *messageHeader = [self.bridge messageHeader];
	BOOL offlineOnly = [self.bridge offlineOnly];
	BOOL recipientContacts = [self.bridge recipientContacts];
	BOOL recipientExistingChats = [self.bridge recipientExistingChats];
	BOOL recipientNewChats = [self.bridge recipientNewChats];
	BOOL recipientNonContacts = [self.bridge recipientNonContacts];
	BOOL saveEnabled = [self.bridge saveEnabled];
	NSString *scheduleHeader = [self.bridge scheduleHeader];
	NSString *scheduleText = [self.bridge scheduleText];
	NSString *screenTitle = [self.bridge screenTitle];
	NSString *shortcutDetail = [self.bridge shortcutDetail];
	NSString *shortcutPreview = [self.bridge shortcutPreview];
	NSString *startDateText = [self.bridge startDateText];
	__weak TGBusinessMessageController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentLeading, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Save();
	rightBarItem.action = ^{ [weakSelf.bridge save]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = saveEnabled;
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:enabledFooter];
	[section1 addRow:[TGTableRow switchRowWithIdentifier:@"enabled" title:enabledTitle on:enabled changed:^(BOOL on) { [weakSelf.bridge setEnabled:on]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:messageHeader footer:nil];
	[section2 addRow:[TGTableRow disclosureRowWithIdentifier:@"message" title:TGStr_Conversation_InputTextPlaceholder() detail:shortcutDetail action:^{ [weakSelf.bridge openMessagePicker]; [weakSelf refreshScreen]; }]];
	if (hasPreview) [section2 addRow:[TGTableRow valueRowWithIdentifier:@"message.preview" title:shortcutPreview detail:@"" copyable:NO]];
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:TGStr_BusinessMessageSetup_RecipientsSectionHeader() footer:TGStr_BusinessMessageSetup_Recipients_AwayMessageFooter()];
	[section3 addRow:[TGTableRow switchRowWithIdentifier:@"recipients.existing" title:TGStr_BusinessMessageSetup_Recipients_CategoryExistingChats() on:recipientExistingChats changed:^(BOOL on) { [weakSelf.bridge setRecipientExistingChats:on]; }]];
	[section3 addRow:[TGTableRow switchRowWithIdentifier:@"recipients.new" title:TGStr_BusinessMessageSetup_Recipients_CategoryNewChats() on:recipientNewChats changed:^(BOOL on) { [weakSelf.bridge setRecipientNewChats:on]; }]];
	[section3 addRow:[TGTableRow switchRowWithIdentifier:@"recipients.contacts" title:TGStr_BusinessMessageSetup_Recipients_CategoryContacts() on:recipientContacts changed:^(BOOL on) { [weakSelf.bridge setRecipientContacts:on]; }]];
	[section3 addRow:[TGTableRow switchRowWithIdentifier:@"recipients.non_contacts" title:TGStr_BusinessMessageSetup_Recipients_CategoryNonContacts() on:recipientNonContacts changed:^(BOOL on) { [weakSelf.bridge setRecipientNonContacts:on]; }]];
	[screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:scheduleHeader footer:nil];
	if (isGreeting) [section4 addRow:[TGTableRow disclosureRowWithIdentifier:@"inactivity" title:TGStr_Business_InactiveFor() detail:inactivityText action:^{ [weakSelf.bridge openInactivityPicker]; [weakSelf refreshScreen]; }]];
	if (isAway) [section4 addRow:[TGTableRow disclosureRowWithIdentifier:@"schedule" title:TGStr_BusinessMessageSetup_ScheduleSectionHeader() detail:scheduleText action:^{ [weakSelf.bridge openSchedulePicker]; [weakSelf refreshScreen]; }]];
	if (isCustomSchedule) [section4 addRow:[TGTableRow disclosureRowWithIdentifier:@"start" title:TGStr_BusinessMessageSetup_ScheduleStartTime() detail:startDateText action:^{ [weakSelf.bridge openStartDatePicker]; [weakSelf refreshScreen]; }]];
	if (isCustomSchedule) [section4 addRow:[TGTableRow disclosureRowWithIdentifier:@"end" title:TGStr_BoostGift_DateEnds() detail:endDateText action:^{ [weakSelf.bridge openEndDatePicker]; [weakSelf refreshScreen]; }]];
	if (isAway) [section4 addRow:[TGTableRow switchRowWithIdentifier:@"offline" title:TGStr_BusinessMessageSetup_SendWhenOffline() on:offlineOnly changed:^(BOOL on) { [weakSelf.bridge setOfflineOnly:on]; }]];
	[screen addSection:section4];
	return screen;
}

@end

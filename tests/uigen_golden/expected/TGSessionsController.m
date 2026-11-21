#import "TGSessionsController.h"
#import "TGSessionsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGSessionsController ()

@property (nonatomic, strong) id<TGSessionsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGSessionsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGSessionsBridge>)bridge {
	__block __weak TGSessionsController *controller = nil;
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
	__weak TGSessionsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGSessionsController *strongSelf = weakSelf;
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
	TGSessionsContent *content = [self.bridge content];
	BOOL hasCurrent = [self.bridge hasCurrent];
	BOOL hasOthers = [self.bridge hasOthers];
	BOOL isLoaded = [self.bridge isLoaded];
	BOOL isLoading = [self.bridge isLoading];
	BOOL loadFailed = [self.bridge loadFailed];
	NSString *othersTitle = [self.bridge othersTitle];
	NSString *ttlTitle = [self.bridge ttlTitle];
	__weak TGSessionsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Settings_Devices() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:TGStr_AuthSessions_ScanFooter()];
	[section1 overrideUntitledHeaderHeight:14];
	[section1 addRow:[[TGTableRow disclosureRowWithIdentifier:@"section1_row1" title:TGStr_AuthSessions_LinkDesktopDevice() detail:nil action:^{ [weakSelf.bridge scanLoginCode]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_AuthSessions_CurrentSession() footer:nil];
	for (id<TGSessionsItem> item in content.currentRows) {
	    if (item.unconfirmed) [section2 addRow:[[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section2_%lld", (long long)item.identifier] title:item.title subtitle:item.subtitle action:nil] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:2 disclosed:NO] withDetailTone:TGTableRowToneDestructive]];
	    if (item.confirmed) [section2 addRow:[[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section2_%lld", (long long)item.identifier] title:item.title subtitle:item.subtitle action:nil] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:2 disclosed:NO] withDetailTone:TGTableRowToneDisabled]];
	}
	if (hasCurrent) [screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:othersTitle footer:TGStr_AuthSessions_TapToSeeDetails()];
	[section3 overrideUntitledHeaderHeight:14];
	section3.loading = isLoading;
	section3.loadFailed = loadFailed;
	section3.loadingFooter = TGStr_Channel_NotificationLoading();
	section3.loadFailedFooter = TGStr_AuthSessions_SessionsLoadFailed();
	section3.emptyFooter = TGStr_AuthSessions_NoOtherActiveSessions();
	section3.removeAction = ^(NSInteger value) { [weakSelf.bridge terminateRowAt:value]; };
	section3.removeTitle = TGStr_AuthSessions_Terminate();
	for (id<TGSessionsItem> item in content.otherRows) {
	    if (item.unconfirmed) [section3 addRow:[[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section3_%lld", (long long)item.identifier] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:2 disclosed:YES] withDetailTone:TGTableRowToneDestructive]];
	    if (item.confirmed) [section3 addRow:[[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section3_%lld", (long long)item.identifier] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:2 disclosed:YES] withDetailTone:TGTableRowToneDisabled]];
	}
	[screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:nil footer:nil];
	[section4 overrideUntitledHeaderHeight:14];
	[section4 addRow:[TGTableRow destructiveRowWithIdentifier:@"section4_row1" title:TGStr_AuthSessions_TerminateOtherSessions() enabled:YES action:^{ [weakSelf.bridge confirmTerminateAll]; [weakSelf refreshScreen]; }]];
	if (hasOthers) [screen addSection:section4];
	TGTableSection *section5 = [TGTableSection sectionWithIdentifier:@"section5" header:TGStr_AuthSessions_TerminateIfAwayTitle() footer:TGStr_AuthSessions_TerminateIfAwayFooter()];
	[section5 addRow:[[TGTableRow disclosureRowWithIdentifier:@"section5_row1" title:TGStr_AuthSessions_TerminateIfAwayFor() detail:ttlTitle action:^{ [weakSelf.bridge showTtlPicker]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleRegular16 detailLines:1 disclosed:NO]];
	if (isLoaded) [screen addSection:section5];
	return screen;
}

@end

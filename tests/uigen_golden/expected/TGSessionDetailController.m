#import "TGSessionDetailController.h"
#import "TGSessionDetailContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGSessionDetailController ()

@property (nonatomic, strong) id<TGSessionDetailBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGSessionDetailController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGSessionDetailBridge>)bridge {
	__block __weak TGSessionDetailController *controller = nil;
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
	__weak TGSessionDetailController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGSessionDetailController *strongSelf = weakSelf;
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
	TGSessionDetailContent *content = [self.bridge content];
	BOOL canAcceptCalls = [self.bridge canAcceptCalls];
	BOOL canAcceptSecrets = [self.bridge canAcceptSecrets];
	BOOL isOtherDevice = [self.bridge isOtherDevice];
	BOOL isUnconfirmed = [self.bridge isUnconfirmed];
	NSString *unconfirmedFooter = [self.bridge unconfirmedFooter];
	__weak TGSessionDetailController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_AuthSessions_SessionDetailTitle() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	[section1 overrideUntitledHeaderHeight:14];
	for (id<TGSessionDetailItem> item in content.infoRows) {
	    [section1 addRow:[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] title:item.title detail:item.detail copyable:NO] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleRegular16 detailLines:1 disclosed:NO]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_AuthSessions_View_AcceptTitle() footer:TGStr_AuthSessions_AcceptsFooter()];
	[section2 addRow:[TGTableRow switchRowWithIdentifier:@"section2_row1" title:TGStr_AuthSessions_View_AcceptIncomingCalls() on:canAcceptCalls changed:^(BOOL on) { [weakSelf.bridge setAcceptsCalls:on]; }]];
	[section2 addRow:[TGTableRow switchRowWithIdentifier:@"section2_row2" title:TGStr_AuthSessions_View_AcceptSecretChats() on:canAcceptSecrets changed:^(BOOL on) { [weakSelf.bridge setAcceptsSecrets:on]; }]];
	if (isOtherDevice) [screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:nil footer:unconfirmedFooter];
	[section3 overrideUntitledHeaderHeight:14];
	if (isUnconfirmed) [section3 addRow:[TGTableRow actionRowWithIdentifier:@"section3_row1" title:TGStr_ChatList_SessionReview_PanelConfirm() enabled:YES action:^{ [weakSelf.bridge confirmSession]; [weakSelf refreshScreen]; }]];
	[section3 addRow:[TGTableRow destructiveRowWithIdentifier:@"section3_row2" title:TGStr_AuthSessions_TerminateSession() enabled:YES action:^{ [weakSelf.bridge confirmTerminate]; [weakSelf refreshScreen]; }]];
	if (isOtherDevice) [screen addSection:section3];
	return screen;
}

@end

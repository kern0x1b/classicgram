#import "TGConnectedWebsitesController.h"
#import "TGConnectedWebsitesContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGConnectedWebsitesController ()

@property (nonatomic, strong) id<TGConnectedWebsitesBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGConnectedWebsitesController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGConnectedWebsitesBridge>)bridge {
	__block __weak TGConnectedWebsitesController *controller = nil;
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
	__weak TGConnectedWebsitesController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGConnectedWebsitesController *strongSelf = weakSelf;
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
	TGConnectedWebsitesContent *content = [self.bridge content];
	NSString *footerText = [self.bridge footerText];
	BOOL hasWebsites = [self.bridge hasWebsites];
	NSString *headerText = [self.bridge headerText];
	__weak TGConnectedWebsitesController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_AuthSessions_LoggedInWithTelegram() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:headerText footer:footerText];
	section1.removeAction = ^(NSInteger value) { [weakSelf.bridge disconnectSiteAt:value]; };
	section1.removeTitle = TGStr_AuthSessions_LogOut();
	for (id<TGConnectedWebsitesItem> item in content.sites) {
	    [section1 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.siteId] title:item.title subtitle:item.subtitle action:nil] styledWithTitleStyle:TGTableTextStyleDefault detailStyle:TGTableTextStyleDefault detailLines:2 disclosed:NO]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	[section2 addRow:[TGTableRow destructiveRowWithIdentifier:@"section2_row1" title:TGStr_AuthSessions_LogOutApplications() enabled:YES action:^{ [weakSelf.screen confirmWithTitle:TGStr_AuthSessions_LogOutApplicationsConfirmTitle() message:TGStr_AuthSessions_LogOutApplicationsConfirmText() button:TGStr_AuthSessions_LogOutApplications() perform:^{ [weakSelf.bridge disconnectAllWithCompletion:^(BOOL success) { [weakSelf.screen finishRequestWithSuccess:success successPolicy:TGTableRequestPolicyNone failurePolicy:TGTableRequestPolicyAlert errorText:TGStr_AuthSessions_AllWebsitesDisconnectFailed()]; }]; }]; }]];
	if (hasWebsites) [screen addSection:section2];
	return screen;
}

@end

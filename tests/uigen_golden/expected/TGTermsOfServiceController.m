#import "TGTermsOfServiceController.h"
#import "TGTermsOfServiceContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGTermsOfServiceController ()

@property (nonatomic, strong) id<TGTermsOfServiceBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGTermsOfServiceController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGTermsOfServiceBridge>)bridge {
	__block __weak TGTermsOfServiceController *controller = nil;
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
	__weak TGTermsOfServiceController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGTermsOfServiceController *strongSelf = weakSelf;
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
	TGTermsOfServiceContent *content = [self.bridge content];
	BOOL canAccept = [self.bridge canAccept];
	__weak TGTermsOfServiceController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Login_TermsOfServiceHeader() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Call_Accept();
	rightBarItem.action = ^{ [weakSelf.bridge acceptTapped]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = canAccept;
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.richFooter = content.body;
	section1.richFooterLink = ^(NSDictionary *link) { [weakSelf.bridge openLink:link]; };
	[section1 addRow:[TGTableRow destructiveRowWithIdentifier:@"section1_row1" title:TGStr_Call_Decline() enabled:YES action:^{ [weakSelf.bridge confirmDecline]; [weakSelf refreshScreen]; }]];
	[screen addSection:section1];
	return screen;
}

@end

#import "TGAgeVerificationController.h"
#import "TGAgeVerificationContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGAgeVerificationController ()

@property (nonatomic, strong) id<TGAgeVerificationBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGAgeVerificationController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGAgeVerificationBridge>)bridge {
	__block __weak TGAgeVerificationController *controller = nil;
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
	__weak TGAgeVerificationController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGAgeVerificationController *strongSelf = weakSelf;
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
	TGAgeVerificationContent *content = [self.bridge content];
	__weak TGAgeVerificationController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_AgeVerification_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	screen.closesWithDone = YES;
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:TGStr_AgeVerification_Text((long)content.minAge)];
	if (content.hasBotUsername) [section1 addRow:[TGTableRow actionRowWithIdentifier:@"section1_row1" title:TGStr_AgeVerification_Verify() enabled:YES action:^{ [weakSelf.bridge verifyPressed]; [weakSelf refreshScreen]; }]];
	[screen addSection:section1];
	return screen;
}

@end

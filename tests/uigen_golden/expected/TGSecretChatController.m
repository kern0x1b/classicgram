#import "TGSecretChatController.h"
#import "TGSecretChatContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableFingerprintData.h"

@interface TGSecretChatController ()

@property (nonatomic, strong) id<TGSecretChatBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGSecretChatController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGSecretChatBridge>)bridge {
	__block __weak TGSecretChatController *controller = nil;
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
	__weak TGSecretChatController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGSecretChatController *strongSelf = weakSelf;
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
	TGSecretChatContent *content = [self.bridge content];
	__weak TGSecretChatController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:content.screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:content.stateHeader footer:content.stateFooter];
	[section1 addRow:[TGTableRow valueRowWithIdentifier:@"section1_row1" title:TGStr_SecretChat_Status() detail:content.stateText copyable:NO]];
	[section1 addRow:[TGTableRow disclosureRowWithIdentifier:@"section1_row2" title:TGStr_SavedMessages_OpenChat() detail:content.openDetail action:^{ [weakSelf.bridge openChat]; [weakSelf refreshScreen]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:content.autodeleteHeader footer:content.autodeleteFooter];
	[section2 addRow:[TGTableRow disclosureRowWithIdentifier:@"section2_row1" title:TGStr_AutoremoveSetup_Title() detail:content.ttlDetail action:^{ [weakSelf.bridge chooseTTL]; [weakSelf refreshScreen]; }]];
	[section2 addRow:[TGTableRow disclosureRowWithIdentifier:@"section2_row2" title:TGStr_SecretChat_DefaultForNewChats() detail:content.defaultDetail action:^{ [weakSelf.bridge chooseDefaultTTL]; [weakSelf refreshScreen]; }]];
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:nil footer:nil];
	[section3 overrideUntitledHeaderHeight:14];
	[section3 addRow:[TGTableRow destructiveRowWithIdentifier:@"section3_row1" title:TGStr_SecretChat_Terminate() enabled:YES action:^{ [weakSelf.bridge confirmTerminate]; [weakSelf refreshScreen]; }]];
	[screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:nil footer:nil];
	[section4 overrideUntitledHeaderHeight:14];
	if (content.hasFingerprint) [section4 addRow:[TGTableRow componentRowWithIdentifier:@"section4_row1" height:210 data:[TGTableFingerprintData dataWithImage:content.fingerprintImage caption:content.fingerprintCaption fingerprint:content.fingerprintHash]]];
	[screen addSection:section4];
	return screen;
}

@end

#import "TGPasscodeController.h"
#import "TGPasscodeContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableOption.h"

@interface TGPasscodeController ()

@property (nonatomic, strong) id<TGPasscodeBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGPasscodeController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGPasscodeBridge>)bridge {
	__block __weak TGPasscodeController *controller = nil;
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
	__weak TGPasscodeController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGPasscodeController *strongSelf = weakSelf;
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
	TGPasscodeContent *content = [self.bridge content];
	NSInteger autoLockSeconds = [self.bridge autoLockSeconds];
	BOOL isPasscodeSet = [self.bridge isPasscodeSet];
	BOOL isSimplePasscode = [self.bridge isSimplePasscode];
	__weak TGPasscodeController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_PrivacySettings_Passcode() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentLeading, TGTableLinkHighlightWhite, TGTableAppearReload, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"lock" header:nil footer:TGStr_Passcode_OnFooter()];
	[section1 addRow:[TGTableRow switchRowWithIdentifier:@"lock" title:TGStr_PrivacySettings_Passcode() on:isPasscodeSet changed:^(BOOL on) { [weakSelf.bridge setPasscodeLockOn:on]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"security" header:nil footer:TGStr_Passcode_AutoLockAndSimpleFooter()];
	[section2 addRow:[TGTableRow choiceRowWithIdentifier:@"auto_lock" title:TGStr_PasscodeSettings_AutoLock() current:(NSInteger)autoLockSeconds options:@[ [TGTableOption optionWithTitle:TGStr_Passcode_AutoLockImmediately() value:0], [TGTableOption optionWithTitle:TGStr_PasscodeSettings_AutoLock_IfAwayFor_1minute() value:60], [TGTableOption optionWithTitle:TGStr_PasscodeSettings_AutoLock_IfAwayFor_5minutes() value:300], [TGTableOption optionWithTitle:TGStr_PasscodeSettings_AutoLock_IfAwayFor_1hour() value:3600], [TGTableOption optionWithTitle:TGStr_PasscodeSettings_AutoLock_IfAwayFor_5hours() value:18000] ] choose:^(NSInteger value) { [weakSelf.bridge setAutoLockSeconds:value]; }]];
	[section2 addRow:[TGTableRow switchRowWithIdentifier:@"simple" title:TGStr_PasscodeSettings_SimplePasscode() on:isSimplePasscode changed:^(BOOL on) { [weakSelf.bridge setSimplePasscodeOn:on]; }]];
	[section2 addRow:[TGTableRow linkRowWithIdentifier:@"change" title:TGStr_PasscodeSettings_ChangePasscode() tone:TGTableRowToneAccent action:^{ [weakSelf.bridge changePasscode]; [weakSelf refreshScreen]; }]];
	if (isPasscodeSet) [screen addSection:section2];
	return screen;
}

@end

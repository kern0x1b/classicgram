#import "TGLoginPhoneController.h"
#import "TGLoginPhoneContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGLoginNoticeData.h"

@interface TGLoginPhoneController ()

@property (nonatomic, strong) id<TGLoginPhoneBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGLoginPhoneController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGLoginPhoneBridge>)bridge {
	__block __weak TGLoginPhoneController *controller = nil;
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
	__weak TGLoginPhoneController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGLoginPhoneController *strongSelf = weakSelf;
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
	TGLoginPhoneContent *content = [self.bridge content];
	__weak TGLoginPhoneController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:content.title copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *leftBarItem = [TGTableBarItem barItem];
	leftBarItem.title = TGStr_Common_Cancel();
	leftBarItem.action = ^{ [weakSelf.bridge cancel]; [weakSelf refreshScreen]; };
	leftBarItem.hidden = !(content.cancellable);
	screen.leftBarItems = @[ leftBarItem ];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Next();
	rightBarItem.action = ^{ [weakSelf.bridge next]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = content.canNext;
	rightBarItem.bold = YES;
	rightBarItem.busy = content.busy;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.headerSlotData = [TGLoginNoticeData dataWithText:content.notice];
	section1.headerSlotHeight = 64;
	[section1 addRow:[TGTableRow disclosureRowWithIdentifier:@"section1_row1" title:content.countryName detail:nil action:^{ [weakSelf.bridge countryPressed]; [weakSelf refreshScreen]; }]];
	[section1 addRow:[[TGTableRow textRowWithIdentifier:@"section1_row2" title:nil text:content.countryCode placeholder:TGStr_Login_CountryCode() numeric:YES secure:NO changed:^(NSString *text) { [weakSelf.bridge countryCodeChanged:text]; }] disabledWhen:content.busy]];
	[section1 addRow:[[[[[TGTableRow textRowWithIdentifier:@"section1_row3" title:nil text:content.phone placeholder:TGStr_Login_PhonePlaceholder() numeric:YES secure:NO changed:^(NSString *text) { [weakSelf.bridge phoneChanged:text]; }] disabledWhen:content.busy] fillingRow] focusingOnShow] submittingWith:^{ [weakSelf.bridge next]; [weakSelf refreshScreen]; }]];
	[screen addSection:section1];
	return screen;
}

@end

#import "TGFrozenAccountController.h"
#import "TGFrozenAccountContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableFormat.h"

@interface TGFrozenAccountController ()

@property (nonatomic, strong) id<TGFrozenAccountBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGFrozenAccountController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGFrozenAccountBridge>)bridge {
	__block __weak TGFrozenAccountController *controller = nil;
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
	__weak TGFrozenAccountController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGFrozenAccountController *strongSelf = weakSelf;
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
	TGFrozenAccountContent *content = [self.bridge content];
	long long deletionDate = [self.bridge deletionDate];
	BOOL hasAppealLink = [self.bridge hasAppealLink];
	__weak TGFrozenAccountController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_FrozenAccount_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *leftBarItem = [TGTableBarItem barItem];
	leftBarItem.title = TGStr_Common_Done();
	leftBarItem.action = ^{ [weakSelf.navigationController.presentingViewController dismissViewControllerAnimated:YES completion:nil]; };
	leftBarItem.bold = YES;
	screen.leftBarItems = @[ leftBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_FrozenAccount_Violation_Title() footer:TGStr_FrozenAccount_Violation_Text()];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_FrozenAccount_ReadOnly_Title() footer:TGStr_FrozenAccount_ReadOnly_Text()];
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:TGStr_FrozenAccount_Appeal_Title() footer:TGStr_FrozenAccount_Appeal_Text(TGTableFormatDate((long long)deletionDate, TGStr_Error_UnreadableData()))];
	if (hasAppealLink) [section3 addRow:[TGTableRow actionRowWithIdentifier:@"section3_row1" title:TGStr_FrozenAccount_SubmitAppeal() enabled:YES action:^{ [weakSelf.bridge appealPressed]; [weakSelf refreshScreen]; }]];
	[screen addSection:section3];
	return screen;
}

@end

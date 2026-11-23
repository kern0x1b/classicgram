#import "TGGiftValueInfoController.h"
#import "TGGiftValueInfoContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGGiftValueInfoController ()

@property (nonatomic, strong) id<TGGiftValueInfoBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGGiftValueInfoController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGGiftValueInfoBridge>)bridge {
	__block __weak TGGiftValueInfoController *controller = nil;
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
	__weak TGGiftValueInfoController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGGiftValueInfoController *strongSelf = weakSelf;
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
	TGGiftValueInfoContent *content = [self.bridge content];
	__weak TGGiftValueInfoController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Gift_View_Value() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:TGStr_Stars_UpgradedGiftInfoFooter()];
	for (id<TGGiftValueInfoItem> item in content.values) {
	    if (item.isFragment) [section1 addRow:[TGTableRow linkRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.position] title:item.title tone:TGTableRowToneAccent action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isPlain) [section1 addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.position] title:item.title detail:item.detail copyable:NO]];
	}
	[screen addSection:section1];
	return screen;
}

@end

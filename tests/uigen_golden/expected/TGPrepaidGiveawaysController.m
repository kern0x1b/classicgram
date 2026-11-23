#import "TGPrepaidGiveawaysController.h"
#import "TGPrepaidGiveawaysContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGPrepaidGiveawaysController ()

@property (nonatomic, strong) id<TGPrepaidGiveawaysBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGPrepaidGiveawaysController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGPrepaidGiveawaysBridge>)bridge {
	__block __weak TGPrepaidGiveawaysController *controller = nil;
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
	__weak TGPrepaidGiveawaysController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGPrepaidGiveawaysController *strongSelf = weakSelf;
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
	TGPrepaidGiveawaysContent *content = [self.bridge content];
	__weak TGPrepaidGiveawaysController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Stats_Boosts_PrepaidGiveawaysTitle() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentLeading, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:TGStr_Stats_Boosts_PrepaidGiveawaysInfo()];
	for (id<TGPrepaidGiveawaysItem> item in content.giveaways) {
	    [section1 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.giveawayId] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section1];
	return screen;
}

@end

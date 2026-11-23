#import "TGSimilarBotsController.h"
#import "TGSimilarBotsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGSimilarBotsController ()

@property (nonatomic, strong) id<TGSimilarBotsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;
- (void)pickItem:(id<TGSimilarBotsItem>)item;

@end

@implementation TGSimilarBotsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGSimilarBotsBridge>)bridge {
	__block __weak TGSimilarBotsController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TGTableStylePlain];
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
	__weak TGSimilarBotsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGSimilarBotsController *strongSelf = weakSelf;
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
	TGSimilarBotsContent *content = [self.bridge content];
	NSString *countText = [self.bridge countText];
	__weak TGSimilarBotsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_PeerInfo_PaneRecommendedBots() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:countText footer:nil];
	section1.loading = !self.loaded && !self.loadFailed;
	section1.loadFailed = self.loadFailed;
	section1.loadingFooter = TGStr_Chat_SimilarBotsLoading();
	section1.loadFailedFooter = TGStr_Chat_SimilarBotsLoadFailed();
	section1.emptyFooter = TGStr_Chat_NoSimilarBotsWereFound();
	for (id<TGSimilarBotsItem> item in content.bots) {
	    [section1 addRow:[TGTableRow avatarRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.userId] title:item.title subtitle:item.subtitle userId:item.userId action:^{ [weakSelf pickItem:item]; }]];
	}
	[screen addSection:section1];
	return screen;
}

- (void)pickItem:(id<TGSimilarBotsItem>)item {
	void (^pick)(id<TGSimilarBotsItem>) = self.onPick;
	[self.navigationController popViewControllerAnimated:YES];
	if (pick)
		pick(item);
}

@end

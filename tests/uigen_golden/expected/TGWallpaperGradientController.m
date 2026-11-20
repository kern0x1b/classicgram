#import "TGWallpaperGradientController.h"
#import "TGWallpaperGradientContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGWallpaperGradientHeaderData.h"
#import "TGWallpaperGradientPresetData.h"

@interface TGWallpaperGradientController ()

@property (nonatomic, strong) id<TGWallpaperGradientBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGWallpaperGradientController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGWallpaperGradientBridge>)bridge {
	__block __weak TGWallpaperGradientController *controller = nil;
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
	__weak TGWallpaperGradientController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGWallpaperGradientController *strongSelf = weakSelf;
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
	TGWallpaperGradientContent *content = [self.bridge content];
	NSInteger bottomColor = [self.bridge bottomColor];
	NSInteger rotation = [self.bridge rotation];
	NSInteger topColor = [self.bridge topColor];
	__weak TGWallpaperGradientController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Wallpaper_Gradient() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	screen.tableHeaderSlotData = [TGWallpaperGradientHeaderData dataWithTop:topColor bottom:bottomColor rotation:rotation];
	screen.tableHeaderSlotHeight = 192;
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	for (id<TGWallpaperGradientItem> item in content.presets) {
	    [section1 addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] height:44 data:[TGWallpaperGradientPresetData dataWithTitle:item.title top:item.topColor bottom:item.bottomColor chosen:item.selected]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section1];
	return screen;
}

@end

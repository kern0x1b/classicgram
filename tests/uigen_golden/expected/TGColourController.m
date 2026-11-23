#import "TGColourController.h"
#import "TGColourContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGColourSwatchRowData.h"

@interface TGColourController ()

@property (nonatomic, strong) id<TGColourBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGColourController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGColourBridge>)bridge {
	__block __weak TGColourController *controller = nil;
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
	__weak TGColourController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGColourController *strongSelf = weakSelf;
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
	TGColourContent *content = [self.bridge content];
	NSString *profileFooter = [self.bridge profileFooter];
	NSString *screenTitle = [self.bridge screenTitle];
	__weak TGColourController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_Misc_NameColourSectionTitle() footer:nil];
	for (id<TGColourItem> item in content.accentRows) {
	    [section1 addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] height:44 data:[TGColourSwatchRowData dataWithTitle:item.title rgb:item.rgb chosen:item.selected]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_Misc_ProfileColourSectionTitle() footer:profileFooter];
	for (id<TGColourItem> item in content.profileRows) {
	    [section2 addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] height:44 data:[TGColourSwatchRowData dataWithTitle:item.title rgb:item.rgb chosen:item.selected]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section2];
	return screen;
}

@end

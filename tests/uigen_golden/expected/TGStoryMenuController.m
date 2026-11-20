#import "TGStoryMenuController.h"
#import "TGStoryMenuContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGStoryMenuController ()

@property (nonatomic, strong) id<TGStoryMenuBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGStoryMenuController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGStoryMenuBridge>)bridge {
	__block __weak TGStoryMenuController *controller = nil;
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
	__weak TGStoryMenuController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGStoryMenuController *strongSelf = weakSelf;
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
	TGStoryMenuContent *content = [self.bridge content];
	NSString *screenTitle = [self.bridge screenTitle];
	__weak TGStoryMenuController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	for (id<TGStoryMenuItem> item in content.library) {
	    [section1 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	for (id<TGStoryMenuItem> item in content.settings) {
	    [section2 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section2];
	return screen;
}

@end

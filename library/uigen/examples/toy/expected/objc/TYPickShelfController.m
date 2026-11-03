#import "TYPickShelfController.h"
#import "TYPickShelfContent.h"
#import "TYStrings.h"
#import "TYTableEnvironment.h"
#import "TYTableKit.h"
#import "TYTableRow.h"
#import "TYTableScreen.h"
#import "TYTableSection.h"
#import "TYTableBarItem.h"

@interface TYPickShelfController ()

@property (nonatomic, strong) id<TYPickShelfBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TYTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;
- (void)pickItem:(id<TYPickShelfItem>)item;

@end

@implementation TYPickShelfController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TYPickShelfBridge>)bridge {
	__block __weak TYPickShelfController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TYTableStyleGrouped];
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
	__weak TYPickShelfController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TYPickShelfController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.loadFailed = YES;
			[strongSelf refreshScreen];
			[[TYTableKit environment] presentToastText:TYStr_Toast_CouldNotLoadShelves() inView:strongSelf.navigationController.view];
			return;
		}
		strongSelf.loaded = YES;
		[strongSelf refreshScreen];
	}];
}

- (TYTableScreen *)buildScreen {
	TYPickShelfContent *content = [self.bridge content];
	__weak TYPickShelfController *weakSelf = self;
	TYTableScreen *screen = [TYTableScreen screenWithTitle:TYStr_Shelf_Title() copiedText:nil fidelity:TYTableFidelityMake(TYTableSeparatorSystem, TYTableAlignmentSystem, TYTableLinkHighlightSystem, TYTableAppearKeep, 8, 1, 44)];
	TYTableSection *section1 = [TYTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	for (id<TYPickShelfItem> item in content.shelves) {
	    [section1 addRow:[[[TYTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.shelfId] title:item.title detail:nil copyable:NO] tappedWith:^{ [weakSelf pickItem:item]; }] checkedWhen:item.selected]];
	}
	[screen addSection:section1];
	return screen;
}

- (void)pickItem:(id<TYPickShelfItem>)item {
	void (^pick)(id<TYPickShelfItem>) = self.onPick;
	[self.navigationController popViewControllerAnimated:YES];
	if (pick)
		pick(item);
}

@end

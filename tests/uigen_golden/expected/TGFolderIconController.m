#import "TGFolderIconController.h"
#import "TGFolderIconContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGFolderIconController ()

@property (nonatomic, strong) id<TGFolderIconBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;
- (void)pickItem:(id<TGFolderIconItem>)item;

@end

@implementation TGFolderIconController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGFolderIconBridge>)bridge {
	__block __weak TGFolderIconController *controller = nil;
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
	__weak TGFolderIconController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGFolderIconController *strongSelf = weakSelf;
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
	TGFolderIconContent *content = [self.bridge content];
	__weak TGFolderIconController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Folders_Icon() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	for (id<TGFolderIconItem> item in content.icons) {
	    [section1 addRow:[[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.iconId] title:item.title detail:nil copyable:NO] tappedWith:^{ [weakSelf pickItem:item]; }] checkedWhen:item.selected]];
	}
	[screen addSection:section1];
	return screen;
}

- (void)pickItem:(id<TGFolderIconItem>)item {
	void (^pick)(id<TGFolderIconItem>) = self.onPick;
	[self.navigationController popViewControllerAnimated:YES];
	if (pick)
		pick(item);
}

@end

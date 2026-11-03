#import "TGPhoneLabelController.h"
#import "TGPhoneLabelContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGPhoneLabelController ()

@property (nonatomic, strong) id<TGPhoneLabelBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;
- (void)pickItem:(id<TGPhoneLabelItem>)item;

@end

@implementation TGPhoneLabelController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGPhoneLabelBridge>)bridge {
	__block __weak TGPhoneLabelController *controller = nil;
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
	__weak TGPhoneLabelController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGPhoneLabelController *strongSelf = weakSelf;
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
	TGPhoneLabelContent *content = [self.bridge content];
	__weak TGPhoneLabelController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_PhoneLabel_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *leftBarItem = [TGTableBarItem barItem];
	leftBarItem.title = TGStr_Common_Cancel();
	leftBarItem.action = ^{ [weakSelf.navigationController.presentingViewController dismissViewControllerAnimated:YES completion:nil]; };
	screen.leftBarItems = @[ leftBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	for (id<TGPhoneLabelItem> item in content.labels) {
	    [section1 addRow:[[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.title] title:item.title detail:nil copyable:NO] tappedWith:^{ [weakSelf pickItem:item]; }] checkedWhen:item.selected]];
	}
	[screen addSection:section1];
	return screen;
}

- (void)pickItem:(id<TGPhoneLabelItem>)item {
	void (^pick)(id<TGPhoneLabelItem>) = self.onPick;
	[self.navigationController popViewControllerAnimated:YES];
	if (pick)
		pick(item);
}

@end

#import "UGBarItemsController.h"
#import "UGBarItemsContent.h"
#import "UGStrings.h"
#import "UGTableEnvironment.h"
#import "UGTableKit.h"
#import "UGTableRow.h"
#import "UGTableScreen.h"
#import "UGTableSection.h"
#import "UGTableBarItem.h"

@interface UGBarItemsController ()

@property (nonatomic, strong) id<UGBarItemsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (UGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation UGBarItemsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<UGBarItemsBridge>)bridge {
	__block __weak UGBarItemsController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:UGTableStyleGrouped];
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
	__weak UGBarItemsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong UGBarItemsController *strongSelf = weakSelf;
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

- (UGTableScreen *)buildScreen {
	UGBarItemsContent *content = [self.bridge content];
	__weak UGBarItemsController *weakSelf = self;
	UGTableScreen *screen = [UGTableScreen screenWithTitle:UGStr_Venue_Title() copiedText:nil fidelity:UGTableFidelityMake(UGTableSeparatorSystem, UGTableAlignmentSystem, UGTableLinkHighlightSystem, UGTableAppearReload, 8, 1, 44)];
	UGTableBarItem *leftBarItem1 = [UGTableBarItem barItem];
	leftBarItem1.title = UGStr_Common_Cancel();
	leftBarItem1.action = ^{ [weakSelf.bridge cancelTapped]; [weakSelf refreshScreen]; };
	leftBarItem1.hidden = !(content.showsCancel);
	UGTableBarItem *leftBarItem2 = [UGTableBarItem barItem];
	leftBarItem2.title = UGStr_Common_Edit();
	leftBarItem2.action = ^{ [weakSelf.navigationController.presentingViewController dismissViewControllerAnimated:YES completion:nil]; };
	screen.leftBarItems = @[ leftBarItem1, leftBarItem2 ];
	UGTableBarItem *rightBarItem1 = [UGTableBarItem barItem];
	rightBarItem1.title = UGStr_Common_Add();
	rightBarItem1.action = ^{ [weakSelf.bridge addTapped]; [weakSelf refreshScreen]; };
	rightBarItem1.bold = NO;
	UGTableBarItem *rightBarItem2 = [UGTableBarItem barItem];
	rightBarItem2.title = UGStr_Common_Done();
	rightBarItem2.action = ^{ [weakSelf.bridge donePicker]; [weakSelf refreshScreen]; };
	rightBarItem2.enabled = content.isEditing;
	rightBarItem2.bold = YES;
	screen.rightBarItems = @[ rightBarItem1, rightBarItem2 ];
	UGTableSection *section1 = [UGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	[section1 addRow:[UGTableRow actionRowWithIdentifier:@"section1_row1" title:UGStr_VenueSetup_SetLocationOnMap() enabled:YES action:^{ [weakSelf.bridge openMap]; [weakSelf refreshScreen]; }]];
	[screen addSection:section1];
	return screen;
}

@end

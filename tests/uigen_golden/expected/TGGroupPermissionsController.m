#import "TGGroupPermissionsController.h"
#import "TGGroupPermissionsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGGroupPermissionsController ()

@property (nonatomic, strong) id<TGGroupPermissionsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;
- (void)save;

@end

@implementation TGGroupPermissionsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGGroupPermissionsBridge>)bridge {
	__block __weak TGGroupPermissionsController *controller = nil;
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
	__weak TGGroupPermissionsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGGroupPermissionsController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.loadFailed = YES;
			[strongSelf refreshScreen];
			[[TGTableKit environment] presentToastText:TGStr_Toast_CouldNotLoadPermissions() inView:strongSelf.navigationController.view];
			return;
		}
		strongSelf.loaded = YES;
		[strongSelf refreshScreen];
	}];
}

- (void)save {
	if (self.saving)
		return;
	[self.tableView endEditing:YES];
	TGGroupPermissionsContent *content = [self.bridge content];
	self.saving = YES;
	[self refreshScreen];
	__weak TGGroupPermissionsController *weakSelf = self;
	[self.bridge commit:^(NSError *error) {
		__strong TGGroupPermissionsController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.saving = NO;
		[strongSelf.screen finishRequestWithSuccess:error == nil successPolicy:(TGTableRequestPolicyPop) failurePolicy:(TGTableRequestPolicyReload | TGTableRequestPolicyToast) errorText:(error == nil ? nil : TGStr_Toast_CouldNotSavePermissions())];
	}];
}

- (TGTableScreen *)buildScreen {
	TGGroupPermissionsContent *content = [self.bridge content];
	__weak TGGroupPermissionsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_GroupInfo_Permissions() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorGrouped, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Done();
	rightBarItem.action = ^{ [weakSelf save]; };
	rightBarItem.enabled = [self canSave];
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_GroupInfo_Permissions_SectionTitle() footer:nil];
	for (id<TGGroupPermissionsItem> item in content.permissions) {
	    [section1 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.key] title:item.title on:item.selected changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	}
	[screen addSection:section1];
	return screen;
}

@end

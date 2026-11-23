#import "TGNewGroupMembersController.h"
#import "TGNewGroupMembersContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGNewGroupMemberData.h"

@interface TGNewGroupMembersController ()

@property (nonatomic, strong) id<TGNewGroupMembersBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGNewGroupMembersController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGNewGroupMembersBridge>)bridge {
	__block __weak TGNewGroupMembersController *controller = nil;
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
	__weak TGNewGroupMembersController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGNewGroupMembersController *strongSelf = weakSelf;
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
	TGNewGroupMembersContent *content = [self.bridge content];
	__weak TGNewGroupMembersController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Compose_NewGroup() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	for (id<TGNewGroupMembersItem> item in content.contacts) {
	    [section1 addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.userId] height:51 data:[TGNewGroupMemberData dataWithTitle:item.title selected:item.selected]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section1];
	return screen;
}

@end

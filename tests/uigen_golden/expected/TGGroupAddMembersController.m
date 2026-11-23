#import "TGGroupAddMembersController.h"
#import "TGGroupAddMembersContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGGroupAddMembersController ()

@property (nonatomic, strong) id<TGGroupAddMembersBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGGroupAddMembersController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGGroupAddMembersBridge>)bridge {
	__block __weak TGGroupAddMembersController *controller = nil;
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
	__weak TGGroupAddMembersController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGGroupAddMembersController *strongSelf = weakSelf;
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
	TGGroupAddMembersContent *content = [self.bridge content];
	BOOL canAdd = [self.bridge canAdd];
	BOOL isSearching = [self.bridge isSearching];
	NSString *statusText = [self.bridge statusText];
	__weak TGGroupAddMembersController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Group_Members_AddMembers() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Contacts_AddContact();
	rightBarItem.action = ^{ [weakSelf.bridge addPicked]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = canAdd;
	rightBarItem.bold = NO;
	screen.rightBarItems = @[ rightBarItem ];
	screen.searchPlaceholder = TGStr_Common_Search();
	screen.searchChanged = ^(NSString *text) { [weakSelf.bridge setSearchText:text]; };
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:statusText];
	section1.loading = isSearching;
	section1.loadFailed = self.loadFailed;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	for (id<TGGroupAddMembersItem> item in content.users) {
	    [section1 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.rowId] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] checkedWhen:item.selected]];
	}
	[screen addSection:section1];
	return screen;
}

@end

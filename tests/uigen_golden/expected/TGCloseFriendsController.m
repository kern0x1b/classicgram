#import "TGCloseFriendsController.h"
#import "TGCloseFriendsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGCloseFriendsController ()

@property (nonatomic, strong) id<TGCloseFriendsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;
- (void)save;

@end

@implementation TGCloseFriendsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGCloseFriendsBridge>)bridge {
	__block __weak TGCloseFriendsController *controller = nil;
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
	__weak TGCloseFriendsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGCloseFriendsController *strongSelf = weakSelf;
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

- (void)save {
	if (self.saving)
		return;
	[self.tableView endEditing:YES];
	TGCloseFriendsContent *content = [self.bridge content];
	self.saving = YES;
	[self refreshScreen];
	__weak TGCloseFriendsController *weakSelf = self;
	[self.bridge commit:^(NSError *error) {
		__strong TGCloseFriendsController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.saving = NO;
		[strongSelf.screen finishRequestWithSuccess:error == nil successPolicy:(TGTableRequestPolicyPop) failurePolicy:(TGTableRequestPolicyReload | TGTableRequestPolicyToast) errorText:(error == nil ? nil : TGStr_Toast_CouldNotSaveCloseFriends())];
	}];
}

- (TGTableScreen *)buildScreen {
	TGCloseFriendsContent *content = [self.bridge content];
	NSString *captionText = [self.bridge captionText];
	__weak TGCloseFriendsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Story_Privacy_CategoryCloseFriends() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Done();
	rightBarItem.action = ^{ [weakSelf save]; };
	rightBarItem.enabled = [self canSave];
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:captionText];
	section1.loading = !self.loaded && !self.loadFailed;
	section1.loadFailed = self.loadFailed;
	section1.loadFailedFooter = TGStr_CloseFriends_LoadFailedFooter();
	for (id<TGCloseFriendsItem> item in content.items) {
	    [section1 addRow:[[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.userId] title:item.title detail:nil copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] checkedWhen:item.selected]];
	}
	[screen addSection:section1];
	return screen;
}

@end

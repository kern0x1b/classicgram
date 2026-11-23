#import "TGCommonGroupsController.h"
#import "TGCommonGroupsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGCommonGroupsController ()

@property (nonatomic, strong) id<TGCommonGroupsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGCommonGroupsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGCommonGroupsBridge>)bridge {
	__block __weak TGCommonGroupsController *controller = nil;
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
	__weak TGCommonGroupsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGCommonGroupsController *strongSelf = weakSelf;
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
	TGCommonGroupsContent *content = [self.bridge content];
	BOOL loadFailedNotice = [self.bridge loadFailedNotice];
	__weak TGCommonGroupsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_UserInfo_GroupsInCommon() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.loading = content.isLoading;
	section1.loadFailed = loadFailedNotice;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.loadFailedFooter = TGStr_UserInfo_GroupsInCommonLoadFailed();
	section1.emptyFooter = TGStr_UserInfo_GroupsInCommonEmpty();
	for (id<TGCommonGroupsItem> item in content.chats) {
	    [section1 addRow:[TGTableRow chatAvatarRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.chatId] title:item.title subtitle:nil chatId:item.chatId action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section1];
	return screen;
}

@end

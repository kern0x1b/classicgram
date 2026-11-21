#import "TGInviteLinksController.h"
#import "TGInviteLinksContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGInviteLinksController ()

@property (nonatomic, strong) id<TGInviteLinksBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGInviteLinksController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGInviteLinksBridge>)bridge {
	__block __weak TGInviteLinksController *controller = nil;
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
	__weak TGInviteLinksController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGInviteLinksController *strongSelf = weakSelf;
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
	TGInviteLinksContent *content = [self.bridge content];
	BOOL canManageFlag = [self.bridge canManageFlag];
	BOOL hasLinks = [self.bridge hasLinks];
	BOOL hasRequests = [self.bridge hasRequests];
	BOOL hasRevokedLinks = [self.bridge hasRevokedLinks];
	NSString *linksFooter = [self.bridge linksFooter];
	NSString *primaryFooter = [self.bridge primaryFooter];
	NSString *requestsFooter = [self.bridge requestsFooter];
	NSString *requestsHeader = [self.bridge requestsHeader];
	__weak TGInviteLinksController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_GroupInfo_InviteLinks() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentLeading, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_ChatList_ContextMenuBadgeNew();
	rightBarItem.action = ^{ [weakSelf.bridge createTapped]; [weakSelf refreshScreen]; };
	rightBarItem.bold = NO;
	rightBarItem.hidden = !(canManageFlag);
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_InviteLink_InviteLink() footer:primaryFooter];
	for (id<TGInviteLinksItem> item in content.primary) {
	    if (item.isAction) [section1 addRow:[TGTableRow actionRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.rowId] title:item.title enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:requestsHeader footer:requestsFooter];
	for (id<TGInviteLinksItem> item in content.requests) {
	    if (item.isRequest) [section2 addRow:[TGTableRow imageRowWithIdentifier:[NSString stringWithFormat:@"section2_%lld", (long long)item.rowId] title:item.title subtitle:item.subtitle image:item.image action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isRequestPlain) [section2 addRow:[TGTableRow imageRowWithIdentifier:[NSString stringWithFormat:@"section2_%lld", (long long)item.rowId] title:item.title subtitle:item.subtitle image:item.image action:nil]];
	    if (item.isAction) [section2 addRow:[TGTableRow actionRowWithIdentifier:[NSString stringWithFormat:@"section2_%lld", (long long)item.rowId] title:item.title enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (hasRequests) [screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:TGStr_InviteLink_AdditionalLinks() footer:linksFooter];
	for (id<TGInviteLinksItem> item in content.links) {
	    if (item.isLink) [section3 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section3_%lld", (long long)item.rowId] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] removableWhen:YES title:item.removeTitle action:^{ [weakSelf.bridge removeItem:item]; }]];
	    if (item.isLinkPlain) [section3 addRow:[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section3_%lld", (long long)item.rowId] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isAction) [section3 addRow:[TGTableRow actionRowWithIdentifier:[NSString stringWithFormat:@"section3_%lld", (long long)item.rowId] title:item.title enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (hasLinks) [screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:TGStr_InviteLink_RevokedLinks() footer:TGStr_InviteLink_RevokedFooter()];
	for (id<TGInviteLinksItem> item in content.revoked) {
	    if (item.isLink) [section4 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section4_%lld", (long long)item.rowId] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] removableWhen:YES title:item.removeTitle action:^{ [weakSelf.bridge removeItem:item]; }]];
	    if (item.isLinkPlain) [section4 addRow:[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section4_%lld", (long long)item.rowId] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isDestructive) [section4 addRow:[TGTableRow destructiveRowWithIdentifier:[NSString stringWithFormat:@"section4_%lld", (long long)item.rowId] title:item.title enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (hasRevokedLinks) [screen addSection:section4];
	return screen;
}

@end

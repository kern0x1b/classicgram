#import "TGProfileController.h"
#import "TGProfileContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGProfileHeader.h"
#import "TGPhotoViewer.h"
#import "TGProfileButtonsRowData.h"
#import "TGProfileDetailRowData.h"

@interface TGProfileController ()

@property (nonatomic, strong) id<TGProfileBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGProfileController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGProfileBridge>)bridge {
	__block __weak TGProfileController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:(bridge != nil && [bridge isPlain]) ? TGTableStylePlain : TGTableStyleGrouped];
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
	__weak TGProfileController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGProfileController *strongSelf = weakSelf;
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
	TGProfileContent *content = [self.bridge content];
	double actionsFooter = [self.bridge actionsFooter];
	NSInteger actionsHeader = [self.bridge actionsHeader];
	double deleteFooter = [self.bridge deleteFooter];
	NSInteger deleteHeader = [self.bridge deleteHeader];
	double detailsFooter = [self.bridge detailsFooter];
	NSInteger detailsHeader = [self.bridge detailsHeader];
	NSString *headerBadge = [self.bridge headerBadge];
	id headerBadgeAnimation = [self.bridge headerBadgeAnimation];
	id headerBadgeImage = [self.bridge headerBadgeImage];
	NSString *headerBadgeTone = [self.bridge headerBadgeTone];
	long long headerChatId = [self.bridge headerChatId];
	NSInteger headerHeight = [self.bridge headerHeight];
	BOOL headerIsChat = [self.bridge headerIsChat];
	NSString *headerStatus = [self.bridge headerStatus];
	long long headerStatusDate = [self.bridge headerStatusDate];
	NSString *headerTitle = [self.bridge headerTitle];
	long long headerUserId = [self.bridge headerUserId];
	BOOL headerVariantIsGroup = [self.bridge headerVariantIsGroup];
	double manageFooter = [self.bridge manageFooter];
	NSInteger manageHeader = [self.bridge manageHeader];
	double mediaFooter = [self.bridge mediaFooter];
	NSInteger mediaHeader = [self.bridge mediaHeader];
	double membersFooter = [self.bridge membersFooter];
	NSInteger membersHeader = [self.bridge membersHeader];
	BOOL notificationsOn = [self.bridge notificationsOn];
	BOOL notificationsVisible = [self.bridge notificationsVisible];
	NSString *pageTitle = [self.bridge pageTitle];
	double personalFooter = [self.bridge personalFooter];
	NSInteger personalHeader = [self.bridge personalHeader];
	NSString *personalTitle = [self.bridge personalTitle];
	BOOL sharedBusy = [self.bridge sharedBusy];
	NSString *sharedDetail = [self.bridge sharedDetail];
	BOOL showsDelete = [self.bridge showsDelete];
	BOOL showsManage = [self.bridge showsManage];
	BOOL showsMembers = [self.bridge showsMembers];
	BOOL showsPersonal = [self.bridge showsPersonal];
	BOOL showsStory = [self.bridge showsStory];
	id storyData = [self.bridge storyData];
	double storyFooter = [self.bridge storyFooter];
	NSInteger storyHeader = [self.bridge storyHeader];
	__weak TGProfileController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:pageTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorGrouped, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	screen.tableFooterHeight = 7;
	TGProfileHeaderData *profileHeader = [TGProfileHeaderData profileHeaderWithVariant:(headerVariantIsGroup ? TGProfileHeaderVariantGroup : TGProfileHeaderVariantUser)];
	profileHeader.userId = headerUserId;
	profileHeader.chatId = headerChatId;
	profileHeader.chat = headerIsChat;
	profileHeader.title = headerTitle;
	profileHeader.badge = headerBadge;
	profileHeader.badgeTone = TGProfileBadgeToneFromText(headerBadgeTone);
	profileHeader.badgeImage = (UIImage *)headerBadgeImage;
	profileHeader.badgeAnimation = (UIView *)headerBadgeAnimation;
	profileHeader.status = headerStatus;
	profileHeader.statusDate = headerStatusDate;
	profileHeader.height = (CGFloat)headerHeight;
	profileHeader.avatarAction = ^{ [weakSelf.bridge avatarPressed]; [weakSelf refreshScreen]; [weakSelf presentPhotoViewer]; };
	profileHeader.statusAction = ^{ [weakSelf.bridge statusPressed]; [weakSelf refreshScreen]; };
	screen.tableHeaderSlotData = profileHeader;
	screen.tableHeaderSlotHeight = profileHeader.height;
	TGPhotoViewerData *photoViewer = [[TGPhotoViewerData alloc] init];
	NSMutableArray *viewerPhotos = [NSMutableArray array];
	for (id<TGProfileItem> item in content.photos) {
		[viewerPhotos addObject:[TGPhotoItem photoWithImage:(UIImage *)item.image needsDownload:item.needsDownload]];
	}
	photoViewer.photos = viewerPhotos;
	photoViewer.pageChanged = ^(NSInteger value) { [weakSelf.bridge photoPaged:value]; };
	photoViewer.longPressed = ^(NSInteger value, CGPoint point) { [weakSelf.bridge photoLongPressed:value point:point]; };
	photoViewer.photoRequested = ^(NSInteger value) { [weakSelf.bridge photoRequested:value]; };
	screen.photoViewerData = photoViewer;
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"story" header:nil footer:nil];
	[section1 overrideUntitledHeaderHeight:(CGFloat)storyHeader];
	[section1 overrideUntitledFooterHeight:(CGFloat)storyFooter];
	[section1 addRow:[TGTableRow componentRowWithIdentifier:@"story" height:43 data:[TGProfileButtonsRowData dataWithData:storyData]]];
	if (showsStory) [screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"details" header:nil footer:nil];
	[section2 overrideUntitledHeaderHeight:(CGFloat)detailsHeader];
	[section2 overrideUntitledFooterHeight:(CGFloat)detailsFooter];
	for (id<TGProfileItem> item in content.details) {
	    if (item.selectable) [section2 addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"details_%@", item.key] height:(NSInteger)item.height data:[TGProfileDetailRowData dataWithData:item.detailData]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.plainDetail) [section2 addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"details_%@", item.key] height:(NSInteger)item.height data:[TGProfileDetailRowData dataWithData:item.detailData]]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"actions" header:nil footer:nil];
	[section3 overrideUntitledHeaderHeight:(CGFloat)actionsHeader];
	[section3 overrideUntitledFooterHeight:(CGFloat)actionsFooter];
	for (id<TGProfileItem> item in content.actions) {
	    [section3 addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"actions_%@", item.key] height:(NSInteger)item.height data:[TGProfileButtonsRowData dataWithData:item.buttonsData]]];
	}
	[screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"personal" header:nil footer:nil];
	[section4 overrideUntitledHeaderHeight:(CGFloat)personalHeader];
	[section4 overrideUntitledFooterHeight:(CGFloat)personalFooter];
	[section4 addRow:[TGTableRow disclosureRowWithIdentifier:@"personal" title:personalTitle detail:nil action:^{ [weakSelf.bridge openPersonal]; [weakSelf refreshScreen]; }]];
	if (showsPersonal) [screen addSection:section4];
	TGTableSection *section5 = [TGTableSection sectionWithIdentifier:@"manage" header:nil footer:nil];
	[section5 overrideUntitledHeaderHeight:(CGFloat)manageHeader];
	[section5 overrideUntitledFooterHeight:(CGFloat)manageFooter];
	for (id<TGProfileItem> item in content.manage) {
	    if (item.isSwitch) [section5 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"manage_%@", item.key] title:item.title on:item.on changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	    if (item.isDisclosure) [section5 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"manage_%@", item.key] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (showsManage) [screen addSection:section5];
	TGTableSection *section6 = [TGTableSection sectionWithIdentifier:@"members" header:nil footer:nil];
	[section6 overrideUntitledHeaderHeight:(CGFloat)membersHeader];
	[section6 overrideUntitledFooterHeight:(CGFloat)membersFooter];
	for (id<TGProfileItem> item in content.members) {
	    if (item.hasUser) [section6 addRow:[TGTableRow avatarRowWithIdentifier:[NSString stringWithFormat:@"members_%lld", (long long)item.userId] title:item.title subtitle:item.detail userId:item.userId action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.noUser) [section6 addRow:[TGTableRow avatarRowWithIdentifier:[NSString stringWithFormat:@"members_%lld", (long long)item.userId] title:item.title subtitle:item.detail userId:item.userId action:nil]];
	}
	if (showsMembers) [screen addSection:section6];
	TGTableSection *section7 = [TGTableSection sectionWithIdentifier:@"media" header:nil footer:nil];
	[section7 overrideUntitledHeaderHeight:(CGFloat)mediaHeader];
	[section7 overrideUntitledFooterHeight:(CGFloat)mediaFooter];
	if (notificationsVisible) [section7 addRow:[TGTableRow switchRowWithIdentifier:@"notifications" title:TGStr_Notifications_Title() on:notificationsOn changed:^(BOOL on) { [weakSelf.bridge notificationsChanged:on]; }]];
	[section7 addRow:[[TGTableRow disclosureRowWithIdentifier:@"shared_media" title:TGStr_GroupInfo_SharedMedia() detail:sharedDetail action:^{ [weakSelf.bridge sharedMediaTapped]; [weakSelf refreshScreen]; }] busyWhen:sharedBusy]];
	[screen addSection:section7];
	TGTableSection *section8 = [TGTableSection sectionWithIdentifier:@"delete" header:nil footer:nil];
	[section8 overrideUntitledHeaderHeight:(CGFloat)deleteHeader];
	[section8 overrideUntitledFooterHeight:(CGFloat)deleteFooter];
	[section8 addRow:[TGTableRow destructiveRowWithIdentifier:@"delete" title:TGStr_UserInfo_DeleteContact() enabled:YES action:^{ [weakSelf.bridge deleteContact]; [weakSelf refreshScreen]; }]];
	if (showsDelete) [screen addSection:section8];
	return screen;
}

@end

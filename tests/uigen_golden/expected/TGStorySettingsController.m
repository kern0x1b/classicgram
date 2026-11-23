#import "TGStorySettingsController.h"
#import "TGStorySettingsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGStorySettingsController ()

@property (nonatomic, strong) id<TGStorySettingsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGStorySettingsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGStorySettingsBridge>)bridge {
	__block __weak TGStorySettingsController *controller = nil;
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
	__weak TGStorySettingsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGStorySettingsController *strongSelf = weakSelf;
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
	TGStorySettingsContent *content = [self.bridge content];
	__weak TGStorySettingsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Stories_StorySettings() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_Notification_Exceptions_StoriesHeader() footer:nil];
	[section1 addRow:[TGTableRow disclosureRowWithIdentifier:@"section1_row1" title:TGStr_PeerInfo_AllowedReactions_Title() detail:content.reactionSourceTitle action:^{ [weakSelf.bridge askReactionSource]; [weakSelf refreshScreen]; }]];
	[section1 addRow:[TGTableRow disclosureRowWithIdentifier:@"section1_row2" title:TGStr_Notifications_MessageNotificationsExceptions() detail:content.exceptionCountText action:^{ [weakSelf.bridge openExceptions]; [weakSelf refreshScreen]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_Stories_PreloadStories() footer:TGStr_Stories_PreloadStoriesFooter()];
	[section2 addRow:[TGTableRow switchRowWithIdentifier:@"section2_row1" title:TGStr_NetworkUsageSettings_Cellular() on:content.preloadOnMobile changed:^(BOOL on) { [weakSelf.bridge setPreloadOnMobile:on completion:^(BOOL success) { [weakSelf.screen finishRequestWithSuccess:success successPolicy:TGTableRequestPolicyNone failurePolicy:TGTableRequestPolicyReload errorText:nil]; }]; }]];
	[section2 addRow:[TGTableRow switchRowWithIdentifier:@"section2_row2" title:TGStr_NetworkUsageSettings_Wifi() on:content.preloadOnWifi changed:^(BOOL on) { [weakSelf.bridge setPreloadOnWifi:on completion:^(BOOL success) { [weakSelf.screen finishRequestWithSuccess:success successPolicy:TGTableRequestPolicyNone failurePolicy:TGTableRequestPolicyReload errorText:nil]; }]; }]];
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:TGStr_PrivacySettings_PrivacyTitle() footer:nil];
	[section3 addRow:[TGTableRow disclosureRowWithIdentifier:@"section3_row1" title:TGStr_PrivacySettings_LastSeenCloseFriends() detail:content.closeFriendsText action:^{ [weakSelf.bridge editCloseFriends]; [weakSelf refreshScreen]; }]];
	[section3 addRow:[TGTableRow disclosureRowWithIdentifier:@"section3_row2" title:TGStr_Story_Privacy_ExcludedPeople() detail:content.hiddenCountText action:^{ [weakSelf.bridge openHiddenPosters]; [weakSelf refreshScreen]; }]];
	[screen addSection:section3];
	return screen;
}

@end

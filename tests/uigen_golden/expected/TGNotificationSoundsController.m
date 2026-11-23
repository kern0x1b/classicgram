#import "TGNotificationSoundsController.h"
#import "TGNotificationSoundsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGNotificationSoundsController ()

@property (nonatomic, strong) id<TGNotificationSoundsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGNotificationSoundsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGNotificationSoundsBridge>)bridge {
	__block __weak TGNotificationSoundsController *controller = nil;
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
	__weak TGNotificationSoundsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGNotificationSoundsController *strongSelf = weakSelf;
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
	TGNotificationSoundsContent *content = [self.bridge content];
	BOOL isLoading = [self.bridge isLoading];
	BOOL loadFailedNotice = [self.bridge loadFailedNotice];
	NSString *soundsFooter = [self.bridge soundsFooter];
	__weak TGNotificationSoundsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Notifications_AlertTones() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:soundsFooter];
	section1.loading = isLoading;
	section1.loadFailed = loadFailedNotice;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.loadFailedFooter = TGStr_Notifications_SavedSoundsLoadFailed();
	for (id<TGNotificationSoundsItem> item in content.sounds) {
	    [section1 addRow:[[[TGTableRow actionRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.soundId] title:item.title enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] withTrailingText:item.trailing] longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]];
	}
	[screen addSection:section1];
	return screen;
}

@end

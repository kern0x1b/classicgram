#import "TGChatBackgroundController.h"
#import "TGChatBackgroundContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGChatBackgroundController ()

@property (nonatomic, strong) id<TGChatBackgroundBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGChatBackgroundController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGChatBackgroundBridge>)bridge {
	__block __weak TGChatBackgroundController *controller = nil;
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
	__weak TGChatBackgroundController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGChatBackgroundController *strongSelf = weakSelf;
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
	TGChatBackgroundContent *content = [self.bridge content];
	BOOL backgroundsFailed = [self.bridge backgroundsFailed];
	BOOL backgroundsPending = [self.bridge backgroundsPending];
	BOOL blurred = [self.bridge blurred];
	__weak TGChatBackgroundController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Wallpaper_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"custom" header:nil footer:TGStr_Chat_WallpaperChatOnlyFooter()];
	[section1 addRow:[TGTableRow actionRowWithIdentifier:@"set_custom" title:TGStr_Wallpaper_SetCustomBackground() enabled:YES action:^{ [weakSelf.bridge setCustomBackground]; [weakSelf refreshScreen]; }]];
	[section1 addRow:[TGTableRow actionRowWithIdentifier:@"reset" title:TGStr_Business_Intro_ResetToDefault() enabled:YES action:^{ [weakSelf.bridge resetBackground]; [weakSelf refreshScreen]; }]];
	[section1 addRow:[TGTableRow switchRowWithIdentifier:@"blur" title:TGStr_Story_Editor_Blur_Title() on:blurred changed:^(BOOL on) { [weakSelf.bridge setBlurred:on]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"backgrounds" header:nil footer:nil];
	section2.loading = backgroundsPending;
	section2.loadFailed = backgroundsFailed;
	section2.loadingFooter = TGStr_Channel_NotificationLoading();
	section2.loadFailedFooter = TGStr_Wallpaper_ListLoadFailed();
	section2.emptyFooter = TGStr_Wallpaper_ListEmpty();
	for (id<TGChatBackgroundItem> item in content.backgroundRows) {
	    [section2 addRow:[[[TGTableRow imageRowWithIdentifier:[NSString stringWithFormat:@"backgrounds_%@", item.identifier] title:item.title subtitle:nil image:item.image action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleSystem detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO] checkedWhen:item.checked]];
	}
	[screen addSection:section2];
	return screen;
}

@end

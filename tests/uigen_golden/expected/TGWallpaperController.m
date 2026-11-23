#import "TGWallpaperController.h"
#import "TGWallpaperContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGWallpaperController ()

@property (nonatomic, strong) id<TGWallpaperBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGWallpaperController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGWallpaperBridge>)bridge {
	__block __weak TGWallpaperController *controller = nil;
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
	__weak TGWallpaperController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGWallpaperController *strongSelf = weakSelf;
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
	TGWallpaperContent *content = [self.bridge content];
	NSString *accountFooter = [self.bridge accountFooter];
	__weak TGWallpaperController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Wallpaper_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:TGStr_Wallpaper_BlurSectionFooter()];
	for (id<TGWallpaperItem> item in content.chooserRows) {
	    if (item.isCustom) [section1 addRow:[[TGTableRow disclosureRowWithIdentifier:@"chooser.custom" title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO]];
	    if (item.isColour) [section1 addRow:[[TGTableRow disclosureRowWithIdentifier:@"chooser.colour" title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO]];
	    if (item.isGradient) [section1 addRow:[[TGTableRow disclosureRowWithIdentifier:@"chooser.gradient" title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO]];
	    if (item.isBlur) [section1 addRow:[[TGTableRow switchRowWithIdentifier:@"chooser.blur" title:item.title on:item.value changed:^(BOOL on) { [weakSelf.bridge changeWallpaperBlurred:on]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO]];
	    if (item.isRemove) [section1 addRow:[TGTableRow destructiveRowWithIdentifier:@"chooser.remove" title:item.title enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_Wallpaper_BuiltInSection() footer:TGStr_Wallpaper_BuiltInSectionFooter()];
	for (id<TGWallpaperItem> item in content.builtinRows) {
	    if (item.isImage) [section2 addRow:[[[TGTableRow imageRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title subtitle:item.detail image:item.image action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO] checkedWhen:item.value]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"account" header:TGStr_Wallpaper_FromYourAccountSection() footer:accountFooter];
	for (id<TGWallpaperItem> item in content.accountRows) {
	    if (item.isStatus) [section3 addRow:[[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"account_%@", item.identifier] title:item.title subtitle:nil action:nil] styledWithTitleStyle:TGTableTextStyleRegular15 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO] withTitleTone:TGTableRowToneMuted]];
	    if (item.isImage) [section3 addRow:[[[[TGTableRow imageRowWithIdentifier:[NSString stringWithFormat:@"account_%@", item.identifier] title:item.title subtitle:item.detail image:item.image action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO] checkedWhen:item.value] longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]];
	}
	[screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:nil footer:TGStr_Wallpaper_ManageListSectionFooter()];
	[section4 addRow:[TGTableRow destructiveRowWithIdentifier:@"reset" title:TGStr_Wallpaper_ResetWallpapers() enabled:YES action:^{ [weakSelf.bridge confirmClearBackgroundList]; [weakSelf refreshScreen]; }]];
	[screen addSection:section4];
	return screen;
}

@end

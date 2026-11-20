#import "TGAppLanguageController.h"
#import "TGAppLanguageContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGAppLanguageController ()

@property (nonatomic, strong) id<TGAppLanguageBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGAppLanguageController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGAppLanguageBridge>)bridge {
	__block __weak TGAppLanguageController *controller = nil;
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
	__weak TGAppLanguageController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGAppLanguageController *strongSelf = weakSelf;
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
	TGAppLanguageContent *content = [self.bridge content];
	BOOL showsTranslateButton = [self.bridge showsTranslateButton];
	__weak TGAppLanguageController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Settings_AppLanguage() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_Translate_Languages_Translation() footer:TGStr_Localization_InterfaceFooter()];
	[section1 addRow:[TGTableRow switchRowWithIdentifier:@"section1_row1" title:TGStr_Localization_ShowTranslate() on:showsTranslateButton changed:^(BOOL on) { [weakSelf.bridge setShowsTranslateButton:on]; [weakSelf refreshScreen]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_Localization_InterfaceLanguage() footer:TGStr_Localization_InterfaceFooter()];
	section2.loading = !self.loaded && !self.loadFailed;
	section2.loadFailed = self.loadFailed;
	section2.loadingFooter = TGStr_Channel_NotificationLoading();
	section2.loadFailedFooter = TGStr_Localization_ListLoadFailed();
	section2.emptyFooter = TGStr_Localization_NoLanguagesAvailable();
	for (id<TGAppLanguageItem> item in content.languages) {
	    [section2 addRow:[[[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO] checkedWhen:item.checked] removableWhen:item.removable title:TGStr_Common_Delete() action:^{ [weakSelf.bridge removeItem:item]; }]];
	}
	[screen addSection:section2];
	return screen;
}

@end

#import "TGEmojiKeywordsController.h"
#import "TGEmojiKeywordsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGEmojiKeywordsController ()

@property (nonatomic, strong) id<TGEmojiKeywordsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGEmojiKeywordsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGEmojiKeywordsBridge>)bridge {
	__block __weak TGEmojiKeywordsController *controller = nil;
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
	__weak TGEmojiKeywordsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGEmojiKeywordsController *strongSelf = weakSelf;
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
	TGEmojiKeywordsContent *content = [self.bridge content];
	NSString *categoriesFooter = [self.bridge categoriesFooter];
	NSString *emojisFooter = [self.bridge emojisFooter];
	NSString *exactHeader = [self.bridge exactHeader];
	BOOL isLoading = [self.bridge isLoading];
	BOOL isSearching = [self.bridge isSearching];
	NSString *screenTitle = [self.bridge screenTitle];
	BOOL searchPending = [self.bridge searchPending];
	BOOL searchVisible = [self.bridge searchVisible];
	BOOL showsCategories = [self.bridge showsCategories];
	BOOL showsEmojis = [self.bridge showsEmojis];
	NSString *suggestionsFooter = [self.bridge suggestionsFooter];
	NSString *suggestionsHeader = [self.bridge suggestionsHeader];
	__weak TGEmojiKeywordsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	screen.searchPlaceholder = TGStr_EmojiSearch_SearchEmojiPlaceholder();
	screen.searchHidden = !(searchVisible);
	screen.searchChanged = ^(NSString *text) { [weakSelf.bridge searchChanged:text]; };
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:categoriesFooter];
	section1.loading = isLoading;
	section1.loadFailed = self.loadFailed;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	for (id<TGEmojiKeywordsItem> item in content.categoryRows) {
	    [section1 addRow:[[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.rowId] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO]];
	}
	if (showsCategories) [screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:emojisFooter];
	for (id<TGEmojiKeywordsItem> item in content.emojiRows) {
	    [section2 addRow:[[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section2_%lld", (long long)item.rowId] title:item.title detail:item.detail copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleRegular24 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO]];
	}
	if (showsEmojis) [screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:exactHeader footer:nil];
	for (id<TGEmojiKeywordsItem> item in content.exactRows) {
	    [section3 addRow:[[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section3_%lld", (long long)item.rowId] title:item.title detail:item.detail copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleRegular24 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO]];
	}
	if (isSearching) [screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:suggestionsHeader footer:suggestionsFooter];
	section4.loading = searchPending;
	section4.loadFailed = self.loadFailed;
	section4.loadingFooter = TGStr_Channel_NotificationLoading();
	for (id<TGEmojiKeywordsItem> item in content.suggestionRows) {
	    [section4 addRow:[[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section4_%lld", (long long)item.rowId] title:item.title detail:item.detail copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleRegular24 detailStyle:TGTableTextStyleRegular16 detailLines:1 disclosed:NO]];
	}
	if (isSearching) [screen addSection:section4];
	return screen;
}

@end

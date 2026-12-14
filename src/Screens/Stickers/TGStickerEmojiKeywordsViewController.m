#import "TGStickerEmojiKeywordsViewController.h"
#import "TGEmojiKeywordsListBridge.h"
#import "TGEmojiKeywordsModels.h"
#import "TGEmojiKeywordsRow.h"
#import "TGStickerCatalogService.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGSnackbar.h"
#import "TGStickerDerivation.h"
#import "TDLib.h"

static const NSTimeInterval kEmojiSearchDelay = 0.3;

@interface TGStickerEmojiKeywordsViewController () <TGEmojiKeywordsListHandler>
@property (nonatomic, strong) NSArray *categories;
@property (nonatomic, strong) NSArray *suggestions;
@property (nonatomic, strong) NSArray *exactEmojis;
@property (nonatomic, copy) NSString *query;
@property (nonatomic, assign) BOOL searching;
@property (nonatomic, assign) BOOL searchPending;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL failed;
@property (nonatomic, strong) TGEmojiKeywordsListBridge *list;
@end

@implementation TGStickerEmojiKeywordsViewController

- (instancetype)init {
	TGEmojiKeywordsListBridge *list = [[TGEmojiKeywordsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	if (self.category) {
		self.loaded = YES;
		[self refreshScreen];
		return;
	}
	[self loadCategories];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(runEmojiSearch)
											   object:nil];
}

- (void)loadCategories {
	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService defaultEmojiCategoriesWithCompletion:^(TDEmojiCategories *result, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.categories = error != nil ? @[] : result.categories;
		strongSelf.failed = (error != nil || strongSelf.categories.count == 0);
		[strongSelf refreshScreen];
	}];
}

- (void)refreshScreen {
	self.list.categoryRowsModels = [self categoryModels];
	self.list.emojiRowsModels = [self emojiModels];
	self.list.exactRowsModels = [self exactModels];
	self.list.suggestionRowsModels = [self suggestionModels];
	[super refreshScreen];
}

- (void)loadModelsWithCompletion:(void (^)(TGEmojiKeywordsModels *container, NSError *error))completion {
	TGEmojiKeywordsModels *container = [[TGEmojiKeywordsModels alloc] init];
	container.categoryRows = [self categoryModels];
	container.emojiRows = [self emojiModels];
	container.exactRows = [self exactModels];
	container.suggestionRows = [self suggestionModels];
	completion(container, nil);
}

- (NSArray *)categoryModels {
	NSMutableArray *rows = [NSMutableArray array];
	for (TDEmojiCategory *category in self.categories) {
		NSInteger count = (NSInteger)TGStickerEmojiCategoryEmojis(category).count;
		TGEmojiKeywordsRow *row = [[TGEmojiKeywordsRow alloc] init];
		row.title = category.name;
		row.detail = count ? [NSString stringWithFormat:@"%ld", (long)count] : @"";
		row.payload = category;
		[rows addObject:row];
	}
	return rows;
}

- (NSArray *)emojiModels {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSString *emoji in [self categoryEmojis]) {
		TGEmojiKeywordsRow *row = [[TGEmojiKeywordsRow alloc] init];
		row.title = emoji;
		row.detail = @"";
		row.payload = emoji;
		[rows addObject:row];
	}
	return rows;
}

- (NSArray *)exactModels {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSString *emoji in self.exactEmojis) {
		TGEmojiKeywordsRow *row = [[TGEmojiKeywordsRow alloc] init];
		row.title = emoji;
		row.detail = @"";
		row.payload = emoji;
		[rows addObject:row];
	}
	return rows;
}

- (NSArray *)suggestionModels {
	NSMutableArray *rows = [NSMutableArray array];
	for (TDEmojiKeyword *suggestion in self.suggestions) {
		TGEmojiKeywordsRow *row = [[TGEmojiKeywordsRow alloc] init];
		row.title = suggestion.emoji;
		row.detail = suggestion.keyword;
		row.payload = suggestion.emoji;
		[rows addObject:row];
	}
	return rows;
}

- (void)selectCategoryRowsModel:(TGEmojiKeywordsRow *)model {
	[self openCategory:model.payload];
}

- (void)selectEmojiRowsModel:(TGEmojiKeywordsRow *)model {
	[self copyEmoji:model.payload];
}

- (void)selectExactRowsModel:(TGEmojiKeywordsRow *)model {
	[self copyEmoji:model.payload];
}

- (void)selectSuggestionRowsModel:(TGEmojiKeywordsRow *)model {
	[self copyEmoji:model.payload];
}

- (NSString *)screenTitle {
	return self.category ? (self.category.name ?: TGStr_EmojiInput_PanelTitleEmoji())
						 : TGStr_Stickers_EmojiKeywords();
}

- (BOOL)searchVisible {
	return self.category == nil;
}

- (BOOL)showsCategories {
	return self.category == nil && !self.searching;
}

- (BOOL)showsEmojis {
	return self.category != nil;
}

- (BOOL)isSearching {
	return self.searching;
}

- (BOOL)isLoading {
	return !self.loaded;
}

- (BOOL)searchPending {
	return self.searchPending;
}

- (void)searchChanged:(NSString *)text {
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(runEmojiSearch)
											   object:nil];
	self.query = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (self.query.length == 0) {
		self.searching = NO;
		self.searchPending = NO;
		self.suggestions = nil;
		self.exactEmojis = nil;
		[self refreshScreen];
		return;
	}
	[self performSelector:@selector(runEmojiSearch) withObject:nil afterDelay:kEmojiSearchDelay];
}

- (void)runEmojiSearch {
	NSString *query = self.query;
	if (query.length == 0)
		return;
	self.searching = YES;
	self.searchPending = YES;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService emojiSuggestionsForText:query completion:^(NSArray<TDEmojiKeyword *> *suggestions, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.searching || ![strongSelf.query isEqualToString:query])
			return;
		strongSelf.searchPending = NO;
		strongSelf.suggestions = error != nil ? @[] : suggestions;
		[strongSelf refreshScreen];
	}];

	[TGStickerCatalogService keywordEmojisWithText:query completion:^(TDEmojis *result, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.searching || ![strongSelf.query isEqualToString:query])
			return;
		strongSelf.exactEmojis = error != nil ? @[] : result.emojis;
		[strongSelf refreshScreen];
	}];
}

- (NSArray *)categoryEmojis {
	return self.category ? TGStickerEmojiCategoryEmojis(self.category) : @[];
}

- (NSString *)categoriesFooter {
	if (self.failed || self.categories.count == 0)
		return TGStr_Stickers_EmojiListLoadFailed();
	return TGStr_Stickers_TypeWordForEmoji();
}

- (NSString *)emojisFooter {
	return [self categoryEmojis].count ? TGStr_Stickers_TapEmojiToCopy() : TGStr_Stickers_CategoryEmpty();
}

- (NSString *)exactHeader {
	return self.exactEmojis.count ? TGStr_Stickers_ExactKeyword() : nil;
}

- (NSString *)suggestionsHeader {
	return self.suggestions.count ? TGStr_Stickers_Suggestions() : nil;
}

- (NSString *)suggestionsFooter {
	if (self.exactEmojis.count == 0 && self.suggestions.count == 0)
		return TGStr_EmojiSearch_SearchEmojiEmptyResult();
	return TGStr_Stickers_TapEmojiToCopy();
}

- (void)openCategory:(TDEmojiCategory *)category {
	TGStickerEmojiKeywordsViewController *next = [[TGStickerEmojiKeywordsViewController alloc] init];
	next.category = category;
	[self.navigationController pushViewController:next animated:YES];
}

- (void)copyEmoji:(NSString *)emoji {
	if (emoji.length == 0)
		return;
	[UIPasteboard generalPasteboard].string = emoji;
	[TGSnackbar showInView:self.view text:TGStr_Conversation_EmojiCopied() seconds:2 onCommit:nil];
}

@end

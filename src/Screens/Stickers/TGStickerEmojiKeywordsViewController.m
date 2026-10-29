#import "TGStickerEmojiKeywordsViewController.h"
#import "TGEmojiKeywordsScreen.h"
#import "TGClient+Stickers.h"
#import "TGTableRow.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGSnackbar.h"
#import "TGStickerDerivation.h"
#import "TDLib.h"

static const NSTimeInterval kEmojiSearchDelay = 0.3;

@interface TGStickerEmojiKeywordsViewController () <TGEmojiKeywordsScreenSource>

@property (nonatomic, strong) NSArray *categories;
@property (nonatomic, strong) NSArray *suggestions;
@property (nonatomic, strong) NSArray *exactEmojis;
@property (nonatomic, copy) NSString *query;
@property (nonatomic, assign) BOOL searching;
@property (nonatomic, assign) BOOL searchPending;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL failed;

@end

@implementation TGStickerEmojiKeywordsViewController

- (instancetype)init {
	__block __weak TGStickerEmojiKeywordsViewController *source = nil;
	self = [super initWithBuilder:^{ return TGEmojiKeywordsScreenBuild(source); } style:TGEmojiKeywordsScreenStyle()];
	if (!self)
		return nil;
	source = self;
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
	[[TGClient shared] emojiCategoriesForStickers:NO completion:^(NSArray *categories) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.failed = (categories.count == 0);
		strongSelf.categories = categories ?: @[];
		[strongSelf refreshScreen];
	}];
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
	[[TGClient shared] emojiSuggestionsForText:query completion:^(NSArray *suggestions) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.searching || ![strongSelf.query isEqualToString:query])
			return;
		strongSelf.searchPending = NO;
		strongSelf.suggestions = suggestions ?: @[];
		[strongSelf refreshScreen];
	}];

	[[TGClient shared] keywordEmojisForText:query completion:^(NSArray *emojis) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.searching || ![strongSelf.query isEqualToString:query])
			return;
		strongSelf.exactEmojis = emojis ?: @[];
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

- (NSArray *)categoryRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	[self.categories enumerateObjectsUsingBlock:^(TDEmojiCategory *category, NSUInteger index, BOOL *stop) {
		NSInteger count = (NSInteger)TGStickerEmojiCategoryEmojis(category).count;
		NSString *identifier = [NSString stringWithFormat:@"category.%lu", (unsigned long)index];
		TGTableRow *row = [TGTableRow disclosureRowWithIdentifier:identifier
															title:category.name ?: @""
														   detail:count ? [NSString stringWithFormat:@"%ld", (long)count] : @""
														   action:^{ [weakSelf openCategory:category]; }];
		row.titleStyle = TGTableTextStyleBold17;
		[rows addObject:row];
	}];
	return rows;
}

- (NSArray *)emojiRows {
	NSMutableArray *rows = [NSMutableArray array];
	[[self categoryEmojis] enumerateObjectsUsingBlock:^(NSString *emoji, NSUInteger index, BOOL *stop) {
		[rows addObject:[self emojiRowWithIdentifier:[NSString stringWithFormat:@"emoji.%lu", (unsigned long)index]
												emoji:emoji]];
	}];
	return rows;
}

- (NSArray *)exactRows {
	NSMutableArray *rows = [NSMutableArray array];
	[self.exactEmojis enumerateObjectsUsingBlock:^(NSString *emoji, NSUInteger index, BOOL *stop) {
		[rows addObject:[self emojiRowWithIdentifier:[NSString stringWithFormat:@"exact.%lu", (unsigned long)index]
												emoji:emoji]];
	}];
	return rows;
}

- (NSArray *)suggestionRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	[self.suggestions enumerateObjectsUsingBlock:^(NSDictionary *suggestion, NSUInteger index, BOOL *stop) {
		NSString *emoji = suggestion[@"emoji"] ?: @"";
		NSString *identifier = [NSString stringWithFormat:@"suggestion.%lu", (unsigned long)index];
		TGTableRow *row = [TGTableRow valueRowWithIdentifier:identifier
													   title:emoji
													  detail:suggestion[@"keyword"] ?: @""
													copyable:NO];
		row.titleStyle = TGTableTextStyleRegular24;
		row.detailStyle = TGTableTextStyleRegular16;
		row.action = ^{ [weakSelf copyEmoji:emoji]; };
		[rows addObject:row];
	}];
	return rows;
}

- (TGTableRow *)emojiRowWithIdentifier:(NSString *)identifier emoji:(NSString *)emoji {
	__weak typeof(self) weakSelf = self;
	TGTableRow *row = [TGTableRow valueRowWithIdentifier:identifier title:emoji ?: @"" detail:@"" copyable:NO];
	row.titleStyle = TGTableTextStyleRegular24;
	row.action = ^{ [weakSelf copyEmoji:emoji]; };
	return row;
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

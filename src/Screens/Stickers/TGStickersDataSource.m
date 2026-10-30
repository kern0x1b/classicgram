#import "TGStickersDataSource.h"

#import "TGStickersViewControllerInternal.h"
#import "TGStickerDerivation.h"
#import "TDLib.h"
#import "TGStickerSearchFooter.h"
#import "TGOwnedStickerSetsViewController.h"
#import "TGPreferenceFlags.h"
#import "TGPreferences.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "TGTableSection.h"
#import "TGTableStickerSetRowData.h"
#import "TGTableStickerTilesRowData.h"
#import "TGTableStickerTrendRowData.h"

static NSInteger TGStickersCountOfSet(TDStickerSetInfo *set) {
	return (NSInteger)set.size;
}

static NSString *TGStickersDetailCount(NSInteger count) {
	return count ? [NSString stringWithFormat:@"%d", (int)count] : @"";
}

@implementation TGStickersDataSource

- (instancetype)initWithPage:(TGStickersPage)page {
	self = [super init];
	if (self) {
		_page = page;
	}
	return self;
}

- (dispatch_block_t)actionOnController:(void (^)(TGStickersViewController *controller))perform {
	__weak TGStickersViewController *weakController = self.controller;
	return ^{
		TGStickersViewController *controller = weakController;
		if (controller)
			perform(controller);
	};
}

#pragma mark - screen

- (TGTableStyle)tableStyle {
	return TGStickersPageIsGrid(self.page) ? TGTableStylePlain : TGTableStyleGrouped;
}

- (NSString *)pageTitle {
	return [self.controller pageTitle];
}

- (BOOL)searchVisible {
	return [self.controller showsSearchBar];
}

- (void)searchChanged:(NSString *)text {
	[self.controller searchTextChanged:text];
}

#pragma mark - bar items

- (NSString *)shareTitle {
	return TGStr_StickerPack_ShareLink();
}

- (BOOL)shareVisible {
	return self.page == TGStickersPageSet;
}

- (void)sharePressed {
	[self.controller shareCurrentSet];
}

- (NSString *)addTitle {
	return TGStr_StickerPack_Add();
}

- (BOOL)addVisible {
	return self.page == TGStickersPageSet && ![self.controller currentSetInstalled];
}

- (NSString *)removeTitle {
	return TGStr_Appearance_RemoveTheme();
}

- (BOOL)removeVisible {
	return self.page == TGStickersPageSet && [self.controller currentSetInstalled] && ![self.controller currentSetIsEditable];
}

- (BOOL)toggleEnabled {
	return !self.controller.setRequestPending;
}

- (void)togglePressed {
	[self.controller toggleCurrentSet];
}

- (NSString *)editStickersTitle {
	return TGStr_StickerPack_EditStickers();
}

- (BOOL)editStickersVisible {
	return self.page == TGStickersPageSet && [self.controller currentSetIsEditable];
}

- (void)editStickersPressed {
	[self.controller editCurrentSet];
}

- (NSString *)editTitle {
	return self.controller.editing ? TGStr_Common_Done() : TGStr_Common_Edit();
}

- (BOOL)editBold {
	return self.controller.editing;
}

- (BOOL)editVisible {
	return [self.controller isReorderPage] && self.controller.sets.count > 0;
}

- (void)editPressed {
	[self.controller toggleEditing];
}

#pragma mark - bottom button

- (NSString *)bottomTitle {
	TGStickersViewController *controller = self.controller;
	BOOL installed = [controller currentSetInstalled];
	if ([controller currentSetIsEditable])
		return TGStr_StickerPack_EditStickers();
	NSInteger count = [controller setStickerCount];
	if (count > 0)
		return installed ? TGStr_StickerPack_RemoveStickerCount(count) : TGStr_StickerPack_AddStickerCount(count);
	return installed ? TGStr_StickerPack_RemoveStickerSet() : TGStr_Conversation_ContextMenuStickerPackAdd();
}

- (BOOL)bottomVisible {
	return self.page == TGStickersPageSet && self.controller.loaded;
}

- (BOOL)bottomEnabled {
	return !self.controller.setRequestPending;
}

- (BOOL)bottomDestructive {
	return [self.controller currentSetInstalled] && ![self.controller currentSetIsEditable];
}

- (BOOL)bottomPositive {
	return ![self bottomDestructive];
}

- (void)bottomPressed {
	if ([self.controller currentSetIsEditable])
		[self.controller editCurrentSet];
	else
		[self.controller toggleCurrentSet];
}

#pragma mark - sections

- (NSArray *)sections {
	TGStickersViewController *controller = self.controller;
	if (!controller)
		return @[];
	if (self.page == TGStickersPageRoot)
		return [self rootSections];
	if ([controller isTwoSectionListPage])
		return [self twoSectionListSections];
	if (TGStickersPageIsGrid(self.page))
		return [self gridSections];
	if ([controller isTrendingPage])
		return [self trendingSections];
	return [self archiveSections];
}

- (NSArray *)rootSections {
	TGStickersViewController *controller = self.controller;
	BOOL searching = controller.searching;
	NSInteger setCount = (NSInteger)controller.sets.count;
	NSMutableArray *sections = [NSMutableArray array];

	if (!searching) {
		TGTableSection *settings = [TGTableSection sectionWithIdentifier:@"settings" header:nil footer:nil];
		[settings addRows:[self settingsRows]];
		[sections addObject:settings];

		TGTableSection *pages = [TGTableSection sectionWithIdentifier:@"pages" header:nil footer:nil];
		[pages addRows:[self rootPageRows]];
		[sections addObject:pages];
	}

	NSString *footer = nil;
	if (searching)
		footer = TGStickerSearchFooterText(controller.searchFailed, controller.sets.count);
	else if (setCount == 0)
		footer = controller.loaded ? nil : TGStr_Channel_NotificationLoading();
	else
		footer = TGStr_StickerPacksSettings_ManagingHelp();
	NSString *header = setCount ? TGStr_Watch_Stickers_StickerPacks() : nil;
	[sections addObject:[self setSectionWithIdentifier:@"sets" header:header footer:footer sets:controller.sets
		button:NO reorderable:!searching removable:!searching]];

	if (!searching) {
		TGTableSection *recent = [TGTableSection sectionWithIdentifier:@"recent" header:nil footer:nil];
		[recent addRow:[TGTableRow destructiveRowWithIdentifier:@"recent.clear" title:TGStr_Stickers_ClearRecent() enabled:YES
			action:[self actionOnController:^(TGStickersViewController *c) { [c clearRecentTapped]; }]]];
			[recent addRow:[TGTableRow destructiveRowWithIdentifier:@"recent.reactions.clear" title:TGStr_Stickers_ClearRecentReactions() enabled:YES
				action:[self actionOnController:^(TGStickersViewController *c) { [c clearRecentReactionsTapped]; }]]];
		[sections addObject:recent];
	}
	return sections;
}

- (NSArray *)twoSectionListSections {
	TGStickersViewController *controller = self.controller;
	TGTableSection *subpages = [TGTableSection sectionWithIdentifier:@"subpages" header:nil footer:nil];
	[subpages addRows:[self subpageRows]];

	NSString *footer = nil;
	if (controller.searching)
		footer = TGStickerSearchFooterText(controller.searchFailed, controller.sets.count);
	else
		footer = [controller isMaskPage] ? TGStr_MaskStickerSettings_Info() : TGStr_EmojiStickerSettings_Info();
	TGTableSection *sets = [self setSectionWithIdentifier:@"sets" header:nil footer:footer sets:controller.sets
		button:NO reorderable:!controller.searching removable:!controller.searching];
	return @[ subpages, sets ];
}

- (NSArray *)archiveSections {
	TGStickersViewController *controller = self.controller;
	NSString *footer = controller.sets.count ? TGStr_StickerPacksSettings_ArchivedPacks_Info() : nil;
	TGTableSection *section = [self setSectionWithIdentifier:@"archive" header:nil footer:footer sets:controller.sets
		button:YES reorderable:NO removable:YES];
	section.loading = !controller.loaded && controller.sets.count == 0;
	section.hasMore = !controller.exhausted;
	__weak TGStickersViewController *weakController = controller;
	section.loadMoreAction = ^{ [weakController loadMoreArchived]; };
	return @[ section ];
}

- (NSArray *)trendingSections {
	TGStickersViewController *controller = self.controller;
	NSString *footer = controller.searching ? TGStickerSearchFooterText(controller.searchFailed, controller.sets.count) : nil;
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"trending" header:nil footer:footer];
	for (TDStickerSetInfo *set in controller.sets)
		[section addRow:[self trendRowForSet:set]];
	section.loading = !controller.loaded && controller.sets.count == 0;
	section.hasMore = !controller.searching && !controller.exhausted;
	__weak TGStickersViewController *weakController = controller;
	section.loadMoreAction = ^{ [weakController loadMoreTrending]; };
	return @[ section ];
}

- (NSArray *)gridSections {
	TGStickersViewController *controller = self.controller;
	NSArray *stickers = controller.stickers ?: @[];
	NSInteger columns = [controller gridColumns];
	__weak TGStickersViewController *weakController = controller;

	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"stickers" header:nil footer:nil];
	section.loading = !controller.loaded && stickers.count == 0;
	for (NSInteger first = 0; first < (NSInteger)stickers.count; first += columns) {
		TGTableStickerTilesRowData *data = [[TGTableStickerTilesRowData alloc] init];
		NSMutableArray *tiles = [NSMutableArray array];
		NSInteger last = MIN(first + columns, (NSInteger)stickers.count);
		for (NSInteger index = first; index < last; index++) {
			TDSticker *sticker = stickers[index];
			TGTableStickerTileItem *item = [[TGTableStickerTileItem alloc] init];
			item.itemId = TGStickerFileId(sticker);
			item.image = [controller imageForSource:[TGStickerCoverSource sourceForSticker:sticker] side:kTileSide]
				?: [controller outlineForSticker:sticker side:kTileSide];
			item.emoji = sticker.emoji;
			long long fileId = item.itemId;
			item.action = ^{ [weakController presentTileSheetForFileId:fileId]; };
			[tiles addObject:item];
		}
		data.tiles = tiles;
		[section addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"tiles.%ld", (long)(first / columns)]
			height:(NSInteger)kGridRowHeight data:data]];
	}
	return @[ section ];
}

#pragma mark - rows

- (NSArray *)settingsRows {
	TGTableRow *suggest = [TGTableRow disclosureRowWithIdentifier:@"settings.suggest" title:TGStr_Stickers_SuggestStickers()
		detail:TGStickersSuggestModeName(TGStickersSuggestMode())
		action:[self actionOnController:^(TGStickersViewController *c) { [c presentSuggestModeSheet]; }]];
	TGTableRow *animated = [TGTableRow switchRowWithIdentifier:@"settings.animated" title:TGStr_StickerPacksSettings_AnimatedStickers()
		on:[TGPreferences stickersLoopAnimatedEnabled]
		changed:^(BOOL on) { [self.controller loopAnimatedChanged:on]; }];
	TGTableRow *keywords = [TGTableRow disclosureRowWithIdentifier:@"settings.keywords" title:TGStr_Stickers_EmojiKeywords()
		detail:@""
		action:[self actionOnController:^(TGStickersViewController *c) { [c openEmojiKeywords]; }]];
	TGTableRow *large = [TGTableRow switchRowWithIdentifier:@"settings.largeEmoji" title:TGStr_Appearance_LargeEmoji()
		on:[TGPreferences stickersLargeEmojiEnabled]
		changed:^(BOOL on) { [self.controller largeEmojiChanged:on]; }];
	return @[ suggest, animated, keywords, large ];
}

- (NSArray *)rootPageRows {
	TGStickersViewController *controller = self.controller;
	NSMutableArray *rows = [NSMutableArray array];
	[rows addObject:[self pageRowWithIdentifier:@"page.trending" title:TGStr_StickerPacksSettings_TrendingStickers()
		detail:controller.trendingNewCount ? TGStr_Stickers_NewCountShort((int)controller.trendingNewCount) : @""
		page:TGStickersPageTrending]];
	if (controller.archivedCount > 0)
		[rows addObject:[self pageRowWithIdentifier:@"page.archived" title:TGStr_StickerPacksSettings_ArchivedPacks()
			detail:TGStickersDetailCount(controller.archivedCount) page:TGStickersPageArchived]];
	if (controller.favouriteCount > 0)
		[rows addObject:[self pageRowWithIdentifier:@"page.favourites" title:TGStr_Stickers_FavoriteStickers()
			detail:TGStickersDetailCount(controller.favouriteCount) page:TGStickersPageFavourites]];
	if (controller.recentCount > 0)
		[rows addObject:[self pageRowWithIdentifier:@"page.recent" title:TGStr_Stickers_FrequentlyUsed()
			detail:TGStickersDetailCount(controller.recentCount) page:(TGStickersPage)kStickersPageRecent]];
	[rows addObject:[self pageRowWithIdentifier:@"page.emoji" title:TGStr_StickersList_EmojiItem()
		detail:TGStickersDetailCount(controller.emojiSetCount) page:(TGStickersPage)kStickersPageEmoji]];
	if (controller.maskCount > 0)
		[rows addObject:[self pageRowWithIdentifier:@"page.masks" title:TGStr_Paint_Masks()
			detail:TGStickersDetailCount(controller.maskCount) page:(TGStickersPage)kStickersPageMasks]];
	[rows addObject:[self pageRowWithIdentifier:@"page.premium" title:TGStr_Stickers_PremiumStickers()
		detail:@"" page:(TGStickersPage)kStickersPagePremium]];
	[rows addObject:[self pageRowWithIdentifier:@"page.greeting" title:TGStr_Stickers_GreetingStickersTitle()
		detail:@"" page:(TGStickersPage)kStickersPageGreeting]];
	[rows addObject:[TGTableRow disclosureRowWithIdentifier:@"page.ownedSets" title:TGStr_Stickers_MyStickerSets()
		detail:@""
		action:[self actionOnController:^(TGStickersViewController *c) { [c openOwnedSets]; }]]];
	return rows;
}

- (NSArray *)subpageRows {
	TGStickersViewController *controller = self.controller;
	if ([controller isEmojiListPage]) {
		return @[
			[self pageRowWithIdentifier:@"subpage.emojiTrending" title:TGStr_EmojiInput_TrendingEmoji()
				detail:TGStickersDetailCount(controller.subpageTrendingCount) page:(TGStickersPage)kStickersPageEmojiTrending],
			[self pageRowWithIdentifier:@"subpage.emojiArchived" title:TGStr_StickersList_ArchivedEmojiItem()
				detail:TGStickersDetailCount(controller.archivedCount) page:(TGStickersPage)kStickersPageEmojiArchived]
		];
	}
	return @[
		[self pageRowWithIdentifier:@"subpage.masksArchived" title:TGStr_StickerPacksSettings_ArchivedMasks()
			detail:TGStickersDetailCount(controller.archivedCount) page:(TGStickersPage)kStickersPageMasksArchived]
	];
}

- (TGTableRow *)pageRowWithIdentifier:(NSString *)identifier title:(NSString *)title detail:(NSString *)detail page:(TGStickersPage)page {
	return [TGTableRow disclosureRowWithIdentifier:identifier title:title detail:detail
		action:[self actionOnController:^(TGStickersViewController *c) { [c openPage:page]; }]];
}

- (TGTableSection *)setSectionWithIdentifier:(NSString *)identifier header:(NSString *)header footer:(NSString *)footer
	sets:(NSArray *)sets button:(BOOL)button reorderable:(BOOL)reorderable removable:(BOOL)removable {
	TGTableSection *section = [TGTableSection sectionWithIdentifier:identifier header:header footer:footer];
	for (TDStickerSetInfo *set in sets)
		[section addRow:[self setRowForSet:set button:button]];
	__weak TGStickersViewController *weakController = self.controller;
	if (reorderable)
		section.reorderAction = ^(NSInteger from, NSInteger to) { [weakController moveSetFromIndex:from toIndex:to]; };
	if (removable) {
		section.removeAction = ^(NSInteger index) { [weakController presentSetSheetAtIndex:index]; };
		section.removeTitle = TGStr_Appearance_RemoveTheme();
	}
	return section;
}

- (TGTableRow *)setRowForSet:(TDStickerSetInfo *)set button:(BOOL)button {
	TGStickersViewController *controller = self.controller;
	long long identifier = set.identifier;
	TGTableStickerSetRowData *data = [[TGTableStickerSetRowData alloc] init];
	data.setId = identifier;
	data.cover = [controller coverForSet:set] ?: [controller initialsCoverForSet:set];
	data.title = set.title;
	data.countText = TGStr_StickerPack_StickerCount(TGStickersCountOfSet(set));
	if (button) {
		BOOL installed = [self isInstalled:set];
		data.buttonTitle = installed ? TGStr_Stickers_Installed() : [self addButtonTitle];
		data.buttonEnabled = !installed;
		data.buttonWide = [controller isArchivePage];
		data.buttonAction = [self actionOnController:^(TGStickersViewController *c) { [c installSet:set]; }];
	}
	TGTableRow *row = [TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"set.%lld", identifier]
		height:(NSInteger)kSetRowHeight data:data];
	return [row tappedWith:[self actionOnController:^(TGStickersViewController *c) { [c openSet:set]; }]];
}

- (TGTableRow *)trendRowForSet:(TDStickerSetInfo *)set {
	TGStickersViewController *controller = self.controller;
	long long identifier = set.identifier;
	TGTableStickerTrendRowData *data = [[TGTableStickerTrendRowData alloc] init];
	data.setId = identifier;
	data.title = set.title;
	data.countText = TGStr_StickerPack_StickerCount(TGStickersCountOfSet(set));
	NSMutableArray *covers = [NSMutableArray array];
	for (TDSticker *sticker in set.covers) {
		UIImage *image = [controller imageForSource:[TGStickerCoverSource sourceForSticker:sticker] side:kTrendCoverSide]
			?: [controller outlineForSticker:sticker side:kTrendCoverSide];
		[covers addObject:image ?: [NSNull null]];
	}
	data.covers = covers;
	BOOL installed = [self isInstalled:set];
	data.buttonTitle = installed ? TGStr_Stickers_Installed() : TGStr_Stickers_Install();
	data.buttonEnabled = !installed;
	data.buttonAction = [self actionOnController:^(TGStickersViewController *c) { [c installSet:set]; }];
	TGTableRow *row = [TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"trend.%lld", identifier]
		height:(NSInteger)kTrendRowHeight data:data];
	return [row tappedWith:[self actionOnController:^(TGStickersViewController *c) { [c openSet:set]; }]];
}

- (BOOL)isInstalled:(TDStickerSetInfo *)set {
	return set.isInstalled || [self.controller.pendingInstallIds containsObject:@(set.identifier)];
}

- (NSString *)addButtonTitle {
	return [self.controller isArchivePage] ? TGStr_StickerPacks_ActionUnarchive() : TGStr_Stickers_Install();
}

@end

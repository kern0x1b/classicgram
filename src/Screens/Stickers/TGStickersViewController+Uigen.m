#import "TGStickersViewControllerInternal.h"
#import "TGStickersRow.h"
#import "TGStickerDerivation.h"
#import "TGStickerSearchFooter.h"
#import "TGDeferredRefresh.h"
#import "TDLib.h"
#import "TGTableStickerSetRowData.h"
#import "TGTableStickerTilesRowData.h"
#import "TGTableStickerTrendRowData.h"
#import "TGPreferenceFlags.h"
#import "TGPreferences.h"
#import "TGPerfSlow.h"
#import "TGStrings.h"
#import "TGStickersModels.h"

static NSString *TGSUDetailCount(NSInteger count) {
	return count ? [NSString stringWithFormat:@"%d", (int)count] : @"";
}

@implementation TGStickersViewController (Uigen)

- (void)refreshScreen {
	[self.deferredRefresh cancel];
	NSTimeInterval applySlowStart = TGPerfSlowBegin();
	[self applyModels];
	TGPerfSlowFinish(@"stickers applyModels", applySlowStart);
	NSTimeInterval superSlowStart = TGPerfSlowBegin();
	[super refreshScreen];
	TGPerfSlowFinish(@"stickers super refreshScreen", superSlowStart);
}

- (TGStickersRow *)rowWithIdentifier:(NSString *)identifier title:(NSString *)title detail:(NSString *)detail payload:(id)payload {
	TGStickersRow *row = [[TGStickersRow alloc] init];
	row.identifier = identifier;
	row.title = title;
	row.detail = detail;
	row.payload = payload;
	return row;
}

- (TGStickersRow *)disclosureRowWithIdentifier:(NSString *)identifier title:(NSString *)title detail:(NSString *)detail payload:(id)payload {
	TGStickersRow *row = [self rowWithIdentifier:identifier title:title detail:detail payload:payload];
	row.isDisclosure = YES;
	return row;
}

- (TGStickersRow *)switchRowWithIdentifier:(NSString *)identifier title:(NSString *)title value:(BOOL)value {
	TGStickersRow *row = [self rowWithIdentifier:identifier title:title detail:@"" payload:nil];
	row.isSwitch = YES;
	row.value = value;
	return row;
}

#pragma mark - models

- (NSArray *)settingsModels {
	NSMutableArray *rows = [NSMutableArray array];
	[rows addObject:[self disclosureRowWithIdentifier:@"settings.suggest" title:TGStr_Stickers_SuggestStickers()
		detail:TGStickersSuggestModeName(TGStickersSuggestMode()) payload:@"suggest"]];
	[rows addObject:[self switchRowWithIdentifier:@"settings.animated" title:TGStr_StickerPacksSettings_AnimatedStickers()
		value:[TGPreferences stickersLoopAnimatedEnabled]]];
	[rows addObject:[self disclosureRowWithIdentifier:@"settings.keywords" title:TGStr_Stickers_EmojiKeywords()
		detail:@"" payload:@"keywords"]];
	[rows addObject:[self switchRowWithIdentifier:@"settings.largeEmoji" title:TGStr_Appearance_LargeEmoji()
		value:[TGPreferences stickersLargeEmojiEnabled]]];
	return rows;
}

- (NSArray *)pageModels {
	NSMutableArray *rows = [NSMutableArray array];
	[rows addObject:[self disclosureRowWithIdentifier:@"page.trending" title:TGStr_StickerPacksSettings_TrendingStickers()
		detail:self.trendingNewCount ? TGStr_Stickers_NewCountShort((int)self.trendingNewCount) : @"" payload:@(TGStickersPageTrending)]];
	if (self.archivedCount > 0)
		[rows addObject:[self disclosureRowWithIdentifier:@"page.archived" title:TGStr_StickerPacksSettings_ArchivedPacks()
			detail:TGSUDetailCount(self.archivedCount) payload:@(TGStickersPageArchived)]];
	if (self.favouriteCount > 0)
		[rows addObject:[self disclosureRowWithIdentifier:@"page.favourites" title:TGStr_Stickers_FavoriteStickers()
			detail:TGSUDetailCount(self.favouriteCount) payload:@(TGStickersPageFavourites)]];
	if (self.recentCount > 0)
		[rows addObject:[self disclosureRowWithIdentifier:@"page.recent" title:TGStr_Stickers_FrequentlyUsed()
			detail:TGSUDetailCount(self.recentCount) payload:@(kStickersPageRecent)]];
	[rows addObject:[self disclosureRowWithIdentifier:@"page.emoji" title:TGStr_StickersList_EmojiItem()
		detail:TGSUDetailCount(self.emojiSetCount) payload:@(kStickersPageEmoji)]];
	if (self.maskCount > 0)
		[rows addObject:[self disclosureRowWithIdentifier:@"page.masks" title:TGStr_Paint_Masks()
			detail:TGSUDetailCount(self.maskCount) payload:@(kStickersPageMasks)]];
	[rows addObject:[self disclosureRowWithIdentifier:@"page.premium" title:TGStr_Stickers_PremiumStickers()
		detail:@"" payload:@(kStickersPagePremium)]];
	[rows addObject:[self disclosureRowWithIdentifier:@"page.greeting" title:TGStr_Stickers_GreetingStickersTitle()
		detail:@"" payload:@(kStickersPageGreeting)]];
	[rows addObject:[self disclosureRowWithIdentifier:@"page.ownedSets" title:TGStr_Stickers_MyStickerSets()
		detail:@"" payload:@"ownedSets"]];
	return rows;
}

- (NSArray *)subpageModels {
	if ([self isEmojiListPage]) {
		return @[
			[self disclosureRowWithIdentifier:@"subpage.emojiTrending" title:TGStr_EmojiInput_TrendingEmoji()
				detail:TGSUDetailCount(self.subpageTrendingCount) payload:@(kStickersPageEmojiTrending)],
			[self disclosureRowWithIdentifier:@"subpage.emojiArchived" title:TGStr_StickersList_ArchivedEmojiItem()
				detail:TGSUDetailCount(self.archivedCount) payload:@(kStickersPageEmojiArchived)],
		];
	}
	return @[
		[self disclosureRowWithIdentifier:@"subpage.masksArchived" title:TGStr_StickerPacksSettings_ArchivedMasks()
			detail:TGSUDetailCount(self.archivedCount) payload:@(kStickersPageMasksArchived)],
	];
}

- (NSArray *)setModelsWithButton:(BOOL)button {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:self.sets.count];
	for (TDStickerSetInfo *set in self.sets) {
		long long identifier = set.identifier;
		TGTableStickerSetRowData *data = [[TGTableStickerSetRowData alloc] init];
		data.setId = identifier;
		data.cover = [self coverForSet:set] ?: [self initialsCoverForSet:set];
		data.title = set.title;
		data.countText = TGStr_StickerPack_StickerCount((NSInteger)set.size);
		if (button) {
			BOOL installed = set.isInstalled || [self.pendingInstallIds containsObject:@(set.identifier)];
			data.buttonTitle = installed ? TGStr_Stickers_Installed() : [self isArchivePage]
				? TGStr_StickerPacks_ActionUnarchive() : TGStr_Stickers_Install();
			data.buttonEnabled = !installed;
			data.buttonWide = [self isArchivePage];
			data.buttonAction = ^{ [weakSelf installSet:set anchor:[weakSelf sheetAnchorForSetRow:set]]; };
		}
		TGStickersRow *row = [self rowWithIdentifier:[NSString stringWithFormat:@"set.%lld", identifier]
			title:data.title detail:data.countText payload:set];
		row.data = data;
		[rows addObject:row];
	}
	return rows;
}

- (NSArray *)trendModels {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:self.sets.count];
	for (TDStickerSetInfo *set in self.sets) {
		long long identifier = set.identifier;
		TGTableStickerTrendRowData *data = [[TGTableStickerTrendRowData alloc] init];
		data.setId = identifier;
		data.title = set.title;
		data.countText = TGStr_StickerPack_StickerCount((NSInteger)set.size);
		NSMutableArray *covers = [NSMutableArray array];
		for (TDSticker *sticker in set.covers) {
			UIImage *image = [self imageForSource:[TGStickerCoverSource sourceForSticker:sticker] side:kTrendCoverSide]
				?: [self outlineForSticker:sticker side:kTrendCoverSide];
			[covers addObject:image ?: [NSNull null]];
		}
		data.covers = covers;
		BOOL installed = set.isInstalled || [self.pendingInstallIds containsObject:@(set.identifier)];
		data.buttonTitle = installed ? TGStr_Stickers_Installed() : TGStr_Stickers_Install();
		data.buttonEnabled = !installed;
		data.buttonAction = ^{ [weakSelf installSet:set anchor:[weakSelf sheetAnchorForRowWithIdentifier:[NSString stringWithFormat:@"trending_trend.%lld", identifier]]]; };
		TGStickersRow *row = [self rowWithIdentifier:[NSString stringWithFormat:@"trend.%lld", identifier]
			title:data.title detail:data.countText payload:set];
		row.data = data;
		[rows addObject:row];
	}
	return rows;
}

- (NSArray *)tileModels {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	NSArray *stickers = self.stickers;
	NSInteger columns = self.gridColumnCount;
	if (columns < 1)
		return rows;
	for (NSInteger first = 0; first < (NSInteger)stickers.count; first += columns) {
		TGTableStickerTilesRowData *data = [[TGTableStickerTilesRowData alloc] init];
		NSMutableArray *tiles = [NSMutableArray array];
		NSInteger last = MIN(first + columns, (NSInteger)stickers.count);
		for (NSInteger index = first; index < last; index++) {
			TDSticker *sticker = stickers[index];
			TGTableStickerTileItem *item = [[TGTableStickerTileItem alloc] init];
			item.itemId = TGStickerFileId(sticker);
			item.image = [self imageForSource:[TGStickerCoverSource sourceForSticker:sticker] side:kTileSide]
				?: [self outlineForSticker:sticker side:kTileSide];
			item.emoji = sticker.emoji;
			long long fileId = item.itemId;
			item.action = ^(CGRect anchor) { [weakSelf presentTileSheetForFileId:fileId anchor:anchor]; };
			[tiles addObject:item];
		}
		data.tiles = tiles;
		TGStickersRow *row = [self rowWithIdentifier:[NSString stringWithFormat:@"tiles.%ld", (long)(first / columns)]
			title:@"" detail:@"" payload:data];
		row.data = data;
		[rows addObject:row];
	}
	return rows;
}

- (void)applyModels {
	NSUInteger visible = TGStickersVisibleLists(self.page, self.searching);
	NSUInteger setLists = visible & (TGStickersVisibleListSets | TGStickersVisibleListSearchSets | TGStickersVisibleListArchive);
	NSArray *setRows = setLists ? [self setModelsWithButton:(visible & TGStickersVisibleListArchive) ? YES : NO] : @[];
	self.list.settingsRowsModels = (visible & TGStickersVisibleListSettings) ? [self settingsModels] : @[];
	self.list.pageRowsModels = (visible & TGStickersVisibleListPages) ? [self pageModels] : @[];
	self.list.subpageRowsModels = (visible & TGStickersVisibleListSubpages) ? [self subpageModels] : @[];
	self.list.setRowsModels = (visible & TGStickersVisibleListSets) ? setRows : @[];
	self.list.searchSetRowsModels = (visible & TGStickersVisibleListSearchSets) ? setRows : @[];
	self.list.archiveRowsModels = (visible & TGStickersVisibleListArchive) ? setRows : @[];
	self.list.trendRowsModels = (visible & TGStickersVisibleListTrend) ? [self trendModels] : @[];
	self.list.tileRowsModels = (visible & TGStickersVisibleListTiles) ? [self tileModels] : @[];
}

- (void)loadModelsWithCompletion:(void (^)(TGStickersModels *container, NSError *error))completion {
	[self applyModels];
	TGStickersModels *container = [[TGStickersModels alloc] init];
	container.settingsRows = self.list.settingsRowsModels;
	container.pageRows = self.list.pageRowsModels;
	container.subpageRows = self.list.subpageRowsModels;
	container.setRows = self.list.setRowsModels;
	container.searchSetRows = self.list.searchSetRowsModels;
	container.archiveRows = self.list.archiveRowsModels;
	container.trendRows = self.list.trendRowsModels;
	container.tileRows = self.list.tileRowsModels;
	completion(container, nil);
}

#pragma mark - screen getters

- (BOOL)isGridPage {
	return TGStickersPageIsGrid(self.page);
}

- (BOOL)searchVisible {
	return [self showsSearchBar];
}

- (NSString *)shareTitle {
	return TGStr_StickerPack_ShareLink();
}

- (BOOL)shareVisible {
	return self.page == TGStickersPageSet;
}

- (NSString *)addTitle {
	return TGStr_StickerPack_Add();
}

- (BOOL)addVisible {
	return self.page == TGStickersPageSet && ![self currentSetInstalled];
}

- (BOOL)toggleEnabled {
	return !self.setRequestPending;
}

- (NSString *)removeTitle {
	return TGStr_Appearance_RemoveTheme();
}

- (BOOL)removeVisible {
	return self.page == TGStickersPageSet && [self currentSetInstalled] && ![self currentSetIsEditable];
}

- (NSString *)editStickersTitle {
	return TGStr_StickerPack_EditStickers();
}

- (BOOL)editStickersVisible {
	return self.page == TGStickersPageSet && [self currentSetIsEditable];
}

- (NSString *)editTitle {
	return self.editing ? TGStr_Common_Done() : TGStr_Common_Edit();
}

- (BOOL)editBold {
	return self.editing;
}

- (BOOL)editVisible {
	return [self isReorderPage] && self.sets.count > 0;
}

- (NSString *)bottomTitle {
	if ([self currentSetIsEditable])
		return TGStr_StickerPack_EditStickers();
	NSInteger count = [self setStickerCount];
	if (count > 0)
		return [self currentSetInstalled]
			? TGStr_StickerPack_RemoveStickerCount(count)
			: TGStr_StickerPack_AddStickerCount(count);
	return [self currentSetInstalled]
		? TGStr_StickerPack_RemoveStickerSet()
		: TGStr_Conversation_ContextMenuStickerPackAdd();
}

- (BOOL)bottomVisible {
	return self.page == TGStickersPageSet && self.loaded;
}

- (BOOL)bottomEnabled {
	return !self.setRequestPending;
}

- (BOOL)bottomDestructive {
	return [self currentSetInstalled] && ![self currentSetIsEditable];
}

- (BOOL)bottomPositive {
	return ![self bottomDestructive];
}

#pragma mark - section visibility, headers and footers

- (BOOL)showsSettings {
	return self.page == TGStickersPageRoot && !self.searching;
}

- (BOOL)showsPages {
	return self.page == TGStickersPageRoot && !self.searching;
}

- (BOOL)showsSearchSets {
	return self.page == TGStickersPageRoot && self.searching;
}

- (BOOL)showsSets {
	return self.page == TGStickersPageRoot && !self.searching;
}

- (BOOL)showsRecent {
	return self.page == TGStickersPageRoot && !self.searching;
}

- (BOOL)showsSubpages {
	return [self isTwoSectionListPage];
}

- (BOOL)showsTwoSectionSets {
	return [self isTwoSectionListPage];
}

- (BOOL)showsArchive {
	return [self isArchivePage];
}

- (BOOL)showsTrending {
	return [self isTrendingPage];
}

- (BOOL)showsGrid {
	return TGStickersPageIsGrid(self.page);
}

- (NSString *)setsHeader {
	return self.sets.count ? TGStr_Watch_Stickers_StickerPacks() : nil;
}

- (NSString *)setsFooter {
	if (!self.sets.count)
		return self.loaded ? nil : TGStr_Channel_NotificationLoading();
	return TGStr_StickerPacksSettings_ManagingHelp();
}

- (NSString *)setsSearchFooter {
	return TGStickerSearchFooterText(self.searchFailed, self.sets.count);
}

- (NSString *)twoSectionFooter {
	if (self.searching)
		return TGStickerSearchFooterText(self.searchFailed, self.sets.count);
	return [self isMaskPage] ? TGStr_MaskStickerSettings_Info() : TGStr_EmojiStickerSettings_Info();
}

- (NSString *)archiveFooter {
	return self.sets.count ? TGStr_StickerPacksSettings_ArchivedPacks_Info() : nil;
}

- (NSString *)trendFooter {
	return self.searching ? TGStickerSearchFooterText(self.searchFailed, self.sets.count) : nil;
}

- (BOOL)archiveLoading {
	return !self.loaded && self.sets.count == 0;
}

- (BOOL)trendLoading {
	return !self.loaded && self.sets.count == 0;
}

- (BOOL)gridLoading {
	return !self.loaded && self.stickers.count == 0;
}

- (BOOL)archiveHasMore {
	return !self.exhausted;
}

- (BOOL)trendHasMore {
	return !self.searching && !self.exhausted;
}

#pragma mark - selection

- (void)selectSettingsRowsModel:(TGStickersRow *)model {
	if ([model.payload isEqualToString:@"suggest"])
		[self presentSuggestModeSheet];
	else if ([model.payload isEqualToString:@"keywords"])
		[self openEmojiKeywords];
}

- (void)setSettingsRowsModel:(TGStickersRow *)model on:(BOOL)on {
	if ([model.identifier isEqualToString:@"settings.animated"])
		[self loopAnimatedChanged:on];
	else if ([model.identifier isEqualToString:@"settings.largeEmoji"])
		[self largeEmojiChanged:on];
}

- (void)selectPageRowsModel:(TGStickersRow *)model {
	if ([model.payload isEqualToString:@"ownedSets"])
		[self openOwnedSets];
	else
		[self openPage:[model.payload integerValue]];
}

- (void)selectSubpageRowsModel:(TGStickersRow *)model {
	[self openPage:[model.payload integerValue]];
}

- (void)selectSetRowsModel:(TGStickersRow *)model {
	[self openSet:model.payload];
}

- (void)selectSearchSetRowsModel:(TGStickersRow *)model {
	[self openSet:model.payload];
}

- (void)selectArchiveRowsModel:(TGStickersRow *)model {
	[self openSet:model.payload];
}

- (void)selectTrendRowsModel:(TGStickersRow *)model {
	[self openSet:model.payload];
}

#pragma mark - actions

- (void)sharePressed {
	[self shareCurrentSetWithAnchor:[self windowRectForRightBarItemAtIndex:0]];
}

- (void)togglePressed {
	[self toggleCurrentSetWithAnchor:[self windowRectForRightBarItemAtIndex:([self addVisible] ? 1 : 2)]];
}

- (void)editStickersPressed {
	[self editCurrentSet];
}

- (void)editPressed {
	[self toggleEditing];
}

- (void)bottomPressed {
	if ([self currentSetIsEditable])
		[self editCurrentSet];
	else
		[self toggleCurrentSetWithAnchor:[self windowRectForBottomButton]];
}

- (void)clearRecentRows {
	[self clearRecentTapped];
}

- (void)clearRecentReactionsRows {
	[self clearRecentReactionsTapped];
}

- (void)moveSet:(NSInteger)from to:(NSInteger)to {
	[self moveSetFromIndex:from toIndex:to];
}

- (void)removeSet:(NSInteger)value {
	[self presentSetSheetAtIndex:value];
}

- (void)loadMoreArchive {
	[self loadMoreArchived];
}

- (void)searchChanged:(NSString *)value {
	[self searchTextChanged:value];
}

@end

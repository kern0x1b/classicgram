#import "TGStickersListBridge.h"
#import "TGStickersRow.h"

@implementation TGStickersListItem

@end

@implementation TGStickersListBridge

- (TGStickersContent *)content {
	TGStickersContent *content = [[TGStickersContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.archiveRowsModels.count];
		for (TGStickersRow *model in self.archiveRowsModels) {
			TGStickersListItem *item = [[TGStickersListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.data = model.data;
			item.detail = model.detail;
			item.identifier = model.identifier;
			item.isDisclosure = model.isDisclosure;
			item.isSwitch = model.isSwitch;
			item.title = model.title;
			item.value = model.value;
			[items addObject:item];
		}
		content.archiveRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.pageRowsModels.count];
		for (TGStickersRow *model in self.pageRowsModels) {
			TGStickersListItem *item = [[TGStickersListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.data = model.data;
			item.detail = model.detail;
			item.identifier = model.identifier;
			item.isDisclosure = model.isDisclosure;
			item.isSwitch = model.isSwitch;
			item.title = model.title;
			item.value = model.value;
			[items addObject:item];
		}
		content.pageRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.searchSetRowsModels.count];
		for (TGStickersRow *model in self.searchSetRowsModels) {
			TGStickersListItem *item = [[TGStickersListItem alloc] init];
			item.model = model;
			item.listIndex = 2;
			item.data = model.data;
			item.detail = model.detail;
			item.identifier = model.identifier;
			item.isDisclosure = model.isDisclosure;
			item.isSwitch = model.isSwitch;
			item.title = model.title;
			item.value = model.value;
			[items addObject:item];
		}
		content.searchSetRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.setRowsModels.count];
		for (TGStickersRow *model in self.setRowsModels) {
			TGStickersListItem *item = [[TGStickersListItem alloc] init];
			item.model = model;
			item.listIndex = 3;
			item.data = model.data;
			item.detail = model.detail;
			item.identifier = model.identifier;
			item.isDisclosure = model.isDisclosure;
			item.isSwitch = model.isSwitch;
			item.title = model.title;
			item.value = model.value;
			[items addObject:item];
		}
		content.setRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.settingsRowsModels.count];
		for (TGStickersRow *model in self.settingsRowsModels) {
			TGStickersListItem *item = [[TGStickersListItem alloc] init];
			item.model = model;
			item.listIndex = 4;
			item.data = model.data;
			item.detail = model.detail;
			item.identifier = model.identifier;
			item.isDisclosure = model.isDisclosure;
			item.isSwitch = model.isSwitch;
			item.title = model.title;
			item.value = model.value;
			[items addObject:item];
		}
		content.settingsRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.subpageRowsModels.count];
		for (TGStickersRow *model in self.subpageRowsModels) {
			TGStickersListItem *item = [[TGStickersListItem alloc] init];
			item.model = model;
			item.listIndex = 5;
			item.data = model.data;
			item.detail = model.detail;
			item.identifier = model.identifier;
			item.isDisclosure = model.isDisclosure;
			item.isSwitch = model.isSwitch;
			item.title = model.title;
			item.value = model.value;
			[items addObject:item];
		}
		content.subpageRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.tileRowsModels.count];
		for (TGStickersRow *model in self.tileRowsModels) {
			TGStickersListItem *item = [[TGStickersListItem alloc] init];
			item.model = model;
			item.listIndex = 6;
			item.data = model.data;
			item.detail = model.detail;
			item.identifier = model.identifier;
			item.isDisclosure = model.isDisclosure;
			item.isSwitch = model.isSwitch;
			item.title = model.title;
			item.value = model.value;
			[items addObject:item];
		}
		content.tileRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.trendRowsModels.count];
		for (TGStickersRow *model in self.trendRowsModels) {
			TGStickersListItem *item = [[TGStickersListItem alloc] init];
			item.model = model;
			item.listIndex = 7;
			item.data = model.data;
			item.detail = model.detail;
			item.identifier = model.identifier;
			item.isDisclosure = model.isDisclosure;
			item.isSwitch = model.isSwitch;
			item.title = model.title;
			item.value = model.value;
			[items addObject:item];
		}
		content.trendRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGStickersListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.archiveRowsModels = error ? nil : modelsByList[@"archiveRows"];
		strongSelf.pageRowsModels = error ? nil : modelsByList[@"pageRows"];
		strongSelf.searchSetRowsModels = error ? nil : modelsByList[@"searchSetRows"];
		strongSelf.setRowsModels = error ? nil : modelsByList[@"setRows"];
		strongSelf.settingsRowsModels = error ? nil : modelsByList[@"settingsRows"];
		strongSelf.subpageRowsModels = error ? nil : modelsByList[@"subpageRows"];
		strongSelf.tileRowsModels = error ? nil : modelsByList[@"tileRows"];
		strongSelf.trendRowsModels = error ? nil : modelsByList[@"trendRows"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGStickersItem>)item {
	TGStickersListItem *listItem = (TGStickersListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectArchiveRowsModel:(TGStickersRow *)listItem.model];
	else if (listItem.listIndex == 1)
		[self.handler selectPageRowsModel:(TGStickersRow *)listItem.model];
	else if (listItem.listIndex == 2)
		[self.handler selectSearchSetRowsModel:(TGStickersRow *)listItem.model];
	else if (listItem.listIndex == 3)
		[self.handler selectSetRowsModel:(TGStickersRow *)listItem.model];
	else if (listItem.listIndex == 4)
		[self.handler selectSettingsRowsModel:(TGStickersRow *)listItem.model];
	else if (listItem.listIndex == 5)
		[self.handler selectSubpageRowsModel:(TGStickersRow *)listItem.model];
	else if (listItem.listIndex == 7)
		[self.handler selectTrendRowsModel:(TGStickersRow *)listItem.model];
}

- (void)toggleItem:(id<TGStickersItem>)item on:(BOOL)on {
	TGStickersListItem *listItem = (TGStickersListItem *)item;
	if (listItem.listIndex == 4)
		[self.handler setSettingsRowsModel:(TGStickersRow *)listItem.model on:on];
}

- (NSString *)pageTitle {
	return [self.handler pageTitle];
}

- (BOOL)isGridPage {
	return [self.handler isGridPage];
}

- (BOOL)searchVisible {
	return [self.handler searchVisible];
}

- (NSString *)shareTitle {
	return [self.handler shareTitle];
}

- (BOOL)shareVisible {
	return [self.handler shareVisible];
}

- (NSString *)addTitle {
	return [self.handler addTitle];
}

- (BOOL)addVisible {
	return [self.handler addVisible];
}

- (BOOL)toggleEnabled {
	return [self.handler toggleEnabled];
}

- (NSString *)removeTitle {
	return [self.handler removeTitle];
}

- (BOOL)removeVisible {
	return [self.handler removeVisible];
}

- (NSString *)editStickersTitle {
	return [self.handler editStickersTitle];
}

- (BOOL)editStickersVisible {
	return [self.handler editStickersVisible];
}

- (NSString *)editTitle {
	return [self.handler editTitle];
}

- (BOOL)editBold {
	return [self.handler editBold];
}

- (BOOL)editVisible {
	return [self.handler editVisible];
}

- (NSString *)bottomTitle {
	return [self.handler bottomTitle];
}

- (BOOL)bottomEnabled {
	return [self.handler bottomEnabled];
}

- (BOOL)bottomVisible {
	return [self.handler bottomVisible];
}

- (BOOL)bottomDestructive {
	return [self.handler bottomDestructive];
}

- (BOOL)bottomPositive {
	return [self.handler bottomPositive];
}

- (BOOL)showsSettings {
	return [self.handler showsSettings];
}

- (BOOL)showsPages {
	return [self.handler showsPages];
}

- (BOOL)showsSearchSets {
	return [self.handler showsSearchSets];
}

- (BOOL)showsSets {
	return [self.handler showsSets];
}

- (BOOL)showsRecent {
	return [self.handler showsRecent];
}

- (BOOL)showsSubpages {
	return [self.handler showsSubpages];
}

- (BOOL)showsTwoSectionSets {
	return [self.handler showsTwoSectionSets];
}

- (BOOL)showsArchive {
	return [self.handler showsArchive];
}

- (BOOL)showsTrending {
	return [self.handler showsTrending];
}

- (BOOL)showsGrid {
	return [self.handler showsGrid];
}

- (NSString *)setsHeader {
	return [self.handler setsHeader];
}

- (NSString *)setsFooter {
	return [self.handler setsFooter];
}

- (NSString *)setsSearchFooter {
	return [self.handler setsSearchFooter];
}

- (NSString *)twoSectionFooter {
	return [self.handler twoSectionFooter];
}

- (NSString *)archiveFooter {
	return [self.handler archiveFooter];
}

- (NSString *)trendFooter {
	return [self.handler trendFooter];
}

- (BOOL)archiveLoading {
	return [self.handler archiveLoading];
}

- (BOOL)trendLoading {
	return [self.handler trendLoading];
}

- (BOOL)gridLoading {
	return [self.handler gridLoading];
}

- (BOOL)archiveHasMore {
	return [self.handler archiveHasMore];
}

- (BOOL)trendHasMore {
	return [self.handler trendHasMore];
}

- (void)bottomPressed {
	[self.handler bottomPressed];
}

- (void)clearRecentReactionsRows {
	[self.handler clearRecentReactionsRows];
}

- (void)clearRecentRows {
	[self.handler clearRecentRows];
}

- (void)editPressed {
	[self.handler editPressed];
}

- (void)editStickersPressed {
	[self.handler editStickersPressed];
}

- (void)loadMoreArchive {
	[self.handler loadMoreArchive];
}

- (void)loadMoreTrending {
	[self.handler loadMoreTrending];
}

- (void)moveSet:(NSInteger)from to:(NSInteger)to {
	[self.handler moveSet:from to:to];
}

- (void)removeSet:(NSInteger)value {
	[self.handler removeSet:value];
}

- (void)searchChanged:(NSString *)value {
	[self.handler searchChanged:value];
}

- (void)sharePressed {
	[self.handler sharePressed];
}

- (void)togglePressed {
	[self.handler togglePressed];
}

@end

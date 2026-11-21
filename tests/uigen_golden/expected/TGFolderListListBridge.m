#import "TGFolderListListBridge.h"
#import "TGFolderListRowFields.h"

@implementation TGFolderListListItem

@end

@implementation TGFolderListListBridge

- (TGFolderListContent *)content {
	TGFolderListContent *content = [[TGFolderListContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.actionsModels.count];
		for (NSDictionary *model in self.actionsModels) {
			TGFolderListListItem *item = [[TGFolderListListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.detail = TGFolderListRowDetail(model);
			item.isAll = TGFolderListRowIsAll(model);
			item.isFolder = TGFolderListRowIsFolder(model);
			item.isNewFolder = TGFolderListRowIsNewFolder(model);
			item.isTags = TGFolderListRowIsTags(model);
			item.key = TGFolderListRowKey(model);
			item.title = TGFolderListRowTitle(model);
			item.value = TGFolderListRowValue(model);
			[items addObject:item];
		}
		content.actions = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.foldersModels.count];
		for (NSDictionary *model in self.foldersModels) {
			TGFolderListListItem *item = [[TGFolderListListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.detail = TGFolderListRowDetail(model);
			item.isAll = TGFolderListRowIsAll(model);
			item.isFolder = TGFolderListRowIsFolder(model);
			item.isNewFolder = TGFolderListRowIsNewFolder(model);
			item.isTags = TGFolderListRowIsTags(model);
			item.key = TGFolderListRowKey(model);
			item.title = TGFolderListRowTitle(model);
			item.value = TGFolderListRowValue(model);
			[items addObject:item];
		}
		content.folders = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.recommendedModels.count];
		for (NSDictionary *model in self.recommendedModels) {
			TGFolderListListItem *item = [[TGFolderListListItem alloc] init];
			item.model = model;
			item.listIndex = 2;
			item.detail = TGFolderListRowDetail(model);
			item.isAll = TGFolderListRowIsAll(model);
			item.isFolder = TGFolderListRowIsFolder(model);
			item.isNewFolder = TGFolderListRowIsNewFolder(model);
			item.isTags = TGFolderListRowIsTags(model);
			item.key = TGFolderListRowKey(model);
			item.title = TGFolderListRowTitle(model);
			item.value = TGFolderListRowValue(model);
			[items addObject:item];
		}
		content.recommended = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGFolderListListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.actionsModels = error ? nil : modelsByList[@"actions"];
		strongSelf.foldersModels = error ? nil : modelsByList[@"folders"];
		strongSelf.recommendedModels = error ? nil : modelsByList[@"recommended"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGFolderListItem>)item {
	TGFolderListListItem *listItem = (TGFolderListListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectActionsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 1)
		[self.handler selectFoldersModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 2)
		[self.handler selectRecommendedModel:(NSDictionary *)listItem.model];
}

- (void)toggleItem:(id<TGFolderListItem>)item on:(BOOL)on {
	TGFolderListListItem *listItem = (TGFolderListListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler setActionsModel:(NSDictionary *)listItem.model on:on];
}

- (void)removeItem:(id<TGFolderListItem>)item {
	TGFolderListListItem *listItem = (TGFolderListListItem *)item;
	if (listItem.listIndex == 1)
		[self.handler removeFoldersModel:(NSDictionary *)listItem.model];
}

- (BOOL)hasRecommended {
	return [self.handler hasRecommended];
}

- (NSString *)listFooter {
	return [self.handler listFooter];
}

- (void)moveFrom:(NSInteger)from to:(NSInteger)to {
	[self.handler moveFrom:from to:to];
}

@end

#import "TGProfileBoostsListBridge.h"
#import "TGProfileBoostsFields.h"

@implementation TGProfileBoostsListItem

@end

@implementation TGProfileBoostsListBridge

- (TGProfileBoostsContent *)content {
	TGProfileBoostsContent *content = [[TGProfileBoostsContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.actionRowsModels.count];
		for (NSDictionary *model in self.actionRowsModels) {
			TGProfileBoostsListItem *item = [[TGProfileBoostsListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.detail = TGProfileBoostsDetail(model);
			item.hasAction = TGProfileBoostsHasAction(model);
			item.identifier = TGProfileBoostsIdentifier(model[@"identifier"]);
			item.isPlain = TGProfileBoostsIsPlain(model);
			item.title = TGProfileBoostsTitle(model);
			[items addObject:item];
		}
		content.actionRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.boosterRowsModels.count];
		for (NSDictionary *model in self.boosterRowsModels) {
			TGProfileBoostsListItem *item = [[TGProfileBoostsListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.detail = TGProfileBoostsDetail(model);
			item.hasAction = TGProfileBoostsHasAction(model);
			item.identifier = TGProfileBoostsIdentifier(model[@"identifier"]);
			item.isPlain = TGProfileBoostsIsPlain(model);
			item.title = TGProfileBoostsTitle(model);
			[items addObject:item];
		}
		content.boosterRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.featureRowsModels.count];
		for (NSDictionary *model in self.featureRowsModels) {
			TGProfileBoostsListItem *item = [[TGProfileBoostsListItem alloc] init];
			item.model = model;
			item.listIndex = 2;
			item.detail = TGProfileBoostsDetail(model);
			item.hasAction = TGProfileBoostsHasAction(model);
			item.identifier = TGProfileBoostsIdentifier(model[@"identifier"]);
			item.isPlain = TGProfileBoostsIsPlain(model);
			item.title = TGProfileBoostsTitle(model);
			[items addObject:item];
		}
		content.featureRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.summaryRowsModels.count];
		for (NSDictionary *model in self.summaryRowsModels) {
			TGProfileBoostsListItem *item = [[TGProfileBoostsListItem alloc] init];
			item.model = model;
			item.listIndex = 3;
			item.detail = TGProfileBoostsDetail(model);
			item.hasAction = TGProfileBoostsHasAction(model);
			item.identifier = TGProfileBoostsIdentifier(model[@"identifier"]);
			item.isPlain = TGProfileBoostsIsPlain(model);
			item.title = TGProfileBoostsTitle(model);
			[items addObject:item];
		}
		content.summaryRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGProfileBoostsListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.actionRowsModels = error ? nil : modelsByList[@"actionRows"];
		strongSelf.boosterRowsModels = error ? nil : modelsByList[@"boosterRows"];
		strongSelf.featureRowsModels = error ? nil : modelsByList[@"featureRows"];
		strongSelf.summaryRowsModels = error ? nil : modelsByList[@"summaryRows"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGProfileBoostsItem>)item {
	TGProfileBoostsListItem *listItem = (TGProfileBoostsListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectActionRowsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 1)
		[self.handler selectBoosterRowsModel:(NSDictionary *)listItem.model];
}

- (NSString *)summaryFooter {
	return [self.handler summaryFooter];
}

- (BOOL)hasStatus {
	return [self.handler hasStatus];
}

- (BOOL)hasBoosters {
	return [self.handler hasBoosters];
}

- (BOOL)hasFeatureRows {
	return [self.handler hasFeatureRows];
}

- (BOOL)canLoadMoreBoosters {
	return [self.handler canLoadMoreBoosters];
}

- (void)loadMoreBoosters {
	[self.handler loadMoreBoosters];
}

@end

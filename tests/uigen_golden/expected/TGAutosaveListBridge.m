#import "TGAutosaveListBridge.h"
#import "TGAutosaveFields.h"

@implementation TGAutosaveListItem

@end

@implementation TGAutosaveListBridge

- (TGAutosaveContent *)content {
	TGAutosaveContent *content = [[TGAutosaveContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.channelRowsModels.count];
		for (NSDictionary *model in self.channelRowsModels) {
			TGAutosaveListItem *item = [[TGAutosaveListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.detail = TGAutosaveDetail(model[@"detail"]);
			item.identifier = TGAutosaveIdentifier(model[@"identifier"]);
			item.isException = TGAutosaveIsException(model[@"isException"]);
			item.isPlaceholder = TGAutosaveIsPlaceholder(model[@"isPlaceholder"]);
			item.on = TGAutosaveOn(model[@"on"]);
			item.title = TGAutosaveTitle(model[@"title"]);
			[items addObject:item];
		}
		content.channelRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.exceptionRowsModels.count];
		for (NSDictionary *model in self.exceptionRowsModels) {
			TGAutosaveListItem *item = [[TGAutosaveListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.detail = TGAutosaveDetail(model[@"detail"]);
			item.identifier = TGAutosaveIdentifier(model[@"identifier"]);
			item.isException = TGAutosaveIsException(model[@"isException"]);
			item.isPlaceholder = TGAutosaveIsPlaceholder(model[@"isPlaceholder"]);
			item.on = TGAutosaveOn(model[@"on"]);
			item.title = TGAutosaveTitle(model[@"title"]);
			[items addObject:item];
		}
		content.exceptionRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.groupRowsModels.count];
		for (NSDictionary *model in self.groupRowsModels) {
			TGAutosaveListItem *item = [[TGAutosaveListItem alloc] init];
			item.model = model;
			item.listIndex = 2;
			item.detail = TGAutosaveDetail(model[@"detail"]);
			item.identifier = TGAutosaveIdentifier(model[@"identifier"]);
			item.isException = TGAutosaveIsException(model[@"isException"]);
			item.isPlaceholder = TGAutosaveIsPlaceholder(model[@"isPlaceholder"]);
			item.on = TGAutosaveOn(model[@"on"]);
			item.title = TGAutosaveTitle(model[@"title"]);
			[items addObject:item];
		}
		content.groupRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.privateRowsModels.count];
		for (NSDictionary *model in self.privateRowsModels) {
			TGAutosaveListItem *item = [[TGAutosaveListItem alloc] init];
			item.model = model;
			item.listIndex = 3;
			item.detail = TGAutosaveDetail(model[@"detail"]);
			item.identifier = TGAutosaveIdentifier(model[@"identifier"]);
			item.isException = TGAutosaveIsException(model[@"isException"]);
			item.isPlaceholder = TGAutosaveIsPlaceholder(model[@"isPlaceholder"]);
			item.on = TGAutosaveOn(model[@"on"]);
			item.title = TGAutosaveTitle(model[@"title"]);
			[items addObject:item];
		}
		content.privateRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGAutosaveListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.channelRowsModels = error ? nil : modelsByList[@"channelRows"];
		strongSelf.exceptionRowsModels = error ? nil : modelsByList[@"exceptionRows"];
		strongSelf.groupRowsModels = error ? nil : modelsByList[@"groupRows"];
		strongSelf.privateRowsModels = error ? nil : modelsByList[@"privateRows"];
		completion(error);
	}];
}

- (void)toggleItem:(id<TGAutosaveItem>)item on:(BOOL)on {
	TGAutosaveListItem *listItem = (TGAutosaveListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler setChannelRowsModel:(NSDictionary *)listItem.model on:on];
	else if (listItem.listIndex == 2)
		[self.handler setGroupRowsModel:(NSDictionary *)listItem.model on:on];
	else if (listItem.listIndex == 3)
		[self.handler setPrivateRowsModel:(NSDictionary *)listItem.model on:on];
}

- (BOOL)autosaveFailed {
	return [self.handler autosaveFailed];
}

- (BOOL)isLoading {
	return [self.handler isLoading];
}

- (void)confirmClearAutosaveExceptions {
	[self.handler confirmClearAutosaveExceptions];
}

- (void)retryPressed {
	[self.handler retryPressed];
}

@end

#import "TGAutoDownloadKindListBridge.h"
#import "TGAutoDownloadKindFields.h"

@implementation TGAutoDownloadKindListItem

@end

@implementation TGAutoDownloadKindListBridge

- (TGAutoDownloadKindContent *)content {
	TGAutoDownloadKindContent *content = [[TGAutoDownloadKindContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.loadingRowsModels.count];
		NSUInteger position = 0;
		for (NSDictionary *model in self.loadingRowsModels) {
			TGAutoDownloadKindListItem *item = [[TGAutoDownloadKindListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.detail = TGAutoDownloadKindDetail(model[@"detail"]);
			item.rowId = (NSInteger)position;
			item.title = TGAutoDownloadKindTitle(model[@"title"]);
			item.value = TGAutoDownloadKindValue(model[@"value"]);
			[items addObject:item];
			position++;
		}
		content.loadingRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.mediaRowsModels.count];
		NSUInteger position = 0;
		for (NSDictionary *model in self.mediaRowsModels) {
			TGAutoDownloadKindListItem *item = [[TGAutoDownloadKindListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.detail = TGAutoDownloadKindDetail(model[@"detail"]);
			item.rowId = (NSInteger)position;
			item.title = TGAutoDownloadKindTitle(model[@"title"]);
			item.value = TGAutoDownloadKindValue(model[@"value"]);
			[items addObject:item];
			position++;
		}
		content.mediaRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGAutoDownloadKindListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.loadingRowsModels = error ? nil : modelsByList[@"loadingRows"];
		strongSelf.mediaRowsModels = error ? nil : modelsByList[@"mediaRows"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGAutoDownloadKindItem>)item {
	TGAutoDownloadKindListItem *listItem = (TGAutoDownloadKindListItem *)item;
	if (listItem.listIndex == 1)
		[self.handler selectMediaRowsModel:(NSDictionary *)listItem.model];
}

- (void)toggleItem:(id<TGAutoDownloadKindItem>)item on:(BOOL)on {
	TGAutoDownloadKindListItem *listItem = (TGAutoDownloadKindListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler setLoadingRowsModel:(NSDictionary *)listItem.model on:on];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (BOOL)autoDownloadEnabled {
	return [self.handler autoDownloadEnabled];
}

- (void)choosePreset {
	[self.handler choosePreset];
}

- (void)setAutoDownloadEnabled:(BOOL)value {
	[self.handler setAutoDownloadEnabled:value];
}

@end

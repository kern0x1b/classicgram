#import "TGDataListBridge.h"
#import "TGDataRowModel.h"

@implementation TGDataListItem

@end

@implementation TGDataListBridge

- (TGDataContent *)content {
	TGDataContent *content = [[TGDataContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.archiveRowsModels.count];
		for (TGDataRowModel *model in self.archiveRowsModels) {
			TGDataListItem *item = [[TGDataListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.identifier = model.identifier;
			item.isReset = model.isReset;
			item.isSwitch = model.isSwitch;
			item.isTopPeers = model.isTopPeers;
			item.on = model.on;
			item.title = model.title;
			[items addObject:item];
		}
		content.archiveRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.privacyRowsModels.count];
		for (TGDataRowModel *model in self.privacyRowsModels) {
			TGDataListItem *item = [[TGDataListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.identifier = model.identifier;
			item.isReset = model.isReset;
			item.isSwitch = model.isSwitch;
			item.isTopPeers = model.isTopPeers;
			item.on = model.on;
			item.title = model.title;
			[items addObject:item];
		}
		content.privacyRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGDataListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.archiveRowsModels = error ? nil : modelsByList[@"archiveRows"];
		strongSelf.privacyRowsModels = error ? nil : modelsByList[@"privacyRows"];
		completion(error);
	}];
}

- (void)toggleItem:(id<TGDataItem>)item on:(BOOL)on {
	TGDataListItem *listItem = (TGDataListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler setArchiveRowsModel:(TGDataRowModel *)listItem.model on:on];
	else if (listItem.listIndex == 1)
		[self.handler setPrivacyRowsModel:(TGDataRowModel *)listItem.model on:on];
}

- (BOOL)dataSaver {
	return [self.handler dataSaver];
}

- (BOOL)topChatsLoaded {
	return [self.handler topChatsLoaded];
}

- (void)clearDatabaseWithCompletion:(void (^)(BOOL success, NSString *message))completion {
	[self.handler clearDatabaseWithCompletion:completion];
}

- (void)deleteSyncedContactsWithCompletion:(void (^)(BOOL success))completion {
	[self.handler deleteSyncedContactsWithCompletion:completion];
}

- (void)openAutoDownload {
	[self.handler openAutoDownload];
}

- (void)openAutosave {
	[self.handler openAutosave];
}

- (void)openCache {
	[self.handler openCache];
}

- (void)openDataUsage {
	[self.handler openDataUsage];
}

- (void)openDevice {
	[self.handler openDevice];
}

- (void)openWebBrowser {
	[self.handler openWebBrowser];
}

- (void)setDataSaver:(BOOL)value {
	[self.handler setDataSaver:value];
}

@end

#import "TGStorageListBridge.h"
#import "TGStorageFields.h"

@implementation TGStorageListItem

@end

@implementation TGStorageListBridge

- (TGStorageContent *)content {
	TGStorageContent *content = [[TGStorageContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.chatRowsModels.count];
		for (NSDictionary *model in self.chatRowsModels) {
			TGStorageListItem *item = [[TGStorageListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.detail = TGStorageFieldText(model[@"detail"]);
			item.identifier = TGStorageFieldText(model[@"identifier"]);
			item.isDisclosure = TGStorageFieldBool(model[@"isDisclosure"]);
			item.isDrafts = TGStorageFieldBool(model[@"isDrafts"]);
			item.isEmpty = TGStorageFieldBool(model[@"isEmpty"]);
			item.isEntry = TGStorageFieldBool(model[@"isEntry"]);
			item.isFileActive = TGStorageFieldBool(model[@"isFileActive"]);
			item.isFileInactive = TGStorageFieldBool(model[@"isFileInactive"]);
			item.isIndexing = TGStorageFieldBool(model[@"isIndexing"]);
			item.isPlain = TGStorageFieldBool(model[@"isPlain"]);
			item.title = TGStorageFieldText(model[@"title"]);
			[items addObject:item];
		}
		content.chatRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.clearRowsModels.count];
		for (NSDictionary *model in self.clearRowsModels) {
			TGStorageListItem *item = [[TGStorageListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.detail = TGStorageFieldText(model[@"detail"]);
			item.identifier = TGStorageFieldText(model[@"identifier"]);
			item.isDisclosure = TGStorageFieldBool(model[@"isDisclosure"]);
			item.isDrafts = TGStorageFieldBool(model[@"isDrafts"]);
			item.isEmpty = TGStorageFieldBool(model[@"isEmpty"]);
			item.isEntry = TGStorageFieldBool(model[@"isEntry"]);
			item.isFileActive = TGStorageFieldBool(model[@"isFileActive"]);
			item.isFileInactive = TGStorageFieldBool(model[@"isFileInactive"]);
			item.isIndexing = TGStorageFieldBool(model[@"isIndexing"]);
			item.isPlain = TGStorageFieldBool(model[@"isPlain"]);
			item.title = TGStorageFieldText(model[@"title"]);
			[items addObject:item];
		}
		content.clearRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.typeRowsModels.count];
		for (NSDictionary *model in self.typeRowsModels) {
			TGStorageListItem *item = [[TGStorageListItem alloc] init];
			item.model = model;
			item.listIndex = 2;
			item.detail = TGStorageFieldText(model[@"detail"]);
			item.identifier = TGStorageFieldText(model[@"identifier"]);
			item.isDisclosure = TGStorageFieldBool(model[@"isDisclosure"]);
			item.isDrafts = TGStorageFieldBool(model[@"isDrafts"]);
			item.isEmpty = TGStorageFieldBool(model[@"isEmpty"]);
			item.isEntry = TGStorageFieldBool(model[@"isEntry"]);
			item.isFileActive = TGStorageFieldBool(model[@"isFileActive"]);
			item.isFileInactive = TGStorageFieldBool(model[@"isFileInactive"]);
			item.isIndexing = TGStorageFieldBool(model[@"isIndexing"]);
			item.isPlain = TGStorageFieldBool(model[@"isPlain"]);
			item.title = TGStorageFieldText(model[@"title"]);
			[items addObject:item];
		}
		content.typeRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGStorageListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.chatRowsModels = error ? nil : modelsByList[@"chatRows"];
		strongSelf.clearRowsModels = error ? nil : modelsByList[@"clearRows"];
		strongSelf.typeRowsModels = error ? nil : modelsByList[@"typeRows"];
		completion(error);
	}];
}

- (void)selectItem:(id<TGStorageItem>)item {
	TGStorageListItem *listItem = (TGStorageListItem *)item;
	if (listItem.listIndex == 0)
		[self.handler selectChatRowsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 1)
		[self.handler selectClearRowsModel:(NSDictionary *)listItem.model];
	else if (listItem.listIndex == 2)
		[self.handler selectTypeRowsModel:(NSDictionary *)listItem.model];
}

- (long long)diskTotal {
	return [self.handler diskTotal];
}

- (long long)diskFree {
	return [self.handler diskFree];
}

- (id)diskTelegramBytes {
	return [self.handler diskTelegramBytes];
}

- (BOOL)statisticsFailed {
	return [self.handler statisticsFailed];
}

- (BOOL)detailFailed {
	return [self.handler detailFailed];
}

- (BOOL)showsRetry {
	return [self.handler showsRetry];
}

- (BOOL)isBusy {
	return [self.handler isBusy];
}

- (BOOL)isWorking {
	return [self.handler isWorking];
}

- (BOOL)clearingDrafts {
	return [self.handler clearingDrafts];
}

- (NSString *)sizeText {
	return [self.handler sizeText];
}

- (NSString *)filesText {
	return [self.handler filesText];
}

- (NSString *)totalText {
	return [self.handler totalText];
}

- (NSString *)freeText {
	return [self.handler freeText];
}

- (BOOL)hasOverview {
	return [self.handler hasOverview];
}

- (BOOL)showsStatistics {
	return [self.handler showsStatistics];
}

- (BOOL)showsChatSection {
	return [self.handler showsChatSection];
}

- (NSString *)keepMediaText {
	return [self.handler keepMediaText];
}

- (NSString *)maxCacheText {
	return [self.handler maxCacheText];
}

- (BOOL)policyEnabled {
	return [self.handler policyEnabled];
}

- (NSString *)downloadsDetailText {
	return [self.handler downloadsDetailText];
}

- (BOOL)canClear {
	return [self.handler canClear];
}

- (void)clearEverythingPressed {
	[self.handler clearEverythingPressed];
}

- (void)keepMediaPressed {
	[self.handler keepMediaPressed];
}

- (void)maxCachePressed {
	[self.handler maxCachePressed];
}

- (void)openDownloads {
	[self.handler openDownloads];
}

- (void)retryPressed {
	[self.handler retryPressed];
}

@end

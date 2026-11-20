#import "TGDataUsageListBridge.h"
#import "TGNetworkUsage.h"
#import "TGDataUsageFields.h"

@implementation TGDataUsageListItem

@end

@implementation TGDataUsageListBridge

- (TGDataUsageContent *)content {
	TGDataUsageContent *content = [[TGDataUsageContent alloc] init];
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.callRowsModels.count];
		NSUInteger position = 0;
		for (TGNetworkUsageBucket *model in self.callRowsModels) {
			TGDataUsageListItem *item = [[TGDataUsageListItem alloc] init];
			item.model = model;
			item.listIndex = 0;
			item.detail = TGDataUsageBytes(model.bytes);
			item.rowId = (long long)position;
			item.title = model.title;
			[items addObject:item];
			position++;
		}
		content.callRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.mediaRowsModels.count];
		NSUInteger position = 0;
		for (TGNetworkUsageBucket *model in self.mediaRowsModels) {
			TGDataUsageListItem *item = [[TGDataUsageListItem alloc] init];
			item.model = model;
			item.listIndex = 1;
			item.detail = TGDataUsageBytes(model.bytes);
			item.rowId = (long long)position;
			item.title = model.title;
			[items addObject:item];
			position++;
		}
		content.mediaRows = items;
	}
	{
		NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.totalRowsModels.count];
		NSUInteger position = 0;
		for (TGNetworkUsageBucket *model in self.totalRowsModels) {
			TGDataUsageListItem *item = [[TGDataUsageListItem alloc] init];
			item.model = model;
			item.listIndex = 2;
			item.detail = TGDataUsageBytes(model.bytes);
			item.rowId = (long long)position;
			item.title = model.title;
			[items addObject:item];
			position++;
		}
		content.totalRows = items;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSDictionary *modelsByList, NSError *error) {
		TGDataUsageListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.callRowsModels = error ? nil : modelsByList[@"callRows"];
		strongSelf.mediaRowsModels = error ? nil : modelsByList[@"mediaRows"];
		strongSelf.totalRowsModels = error ? nil : modelsByList[@"totalRows"];
		completion(error);
	}];
}

- (BOOL)loadFailed {
	return [self.handler loadFailed];
}

- (NSString *)resetResultText {
	return [self.handler resetResultText];
}

- (BOOL)hasUsage {
	return [self.handler hasUsage];
}

- (BOOL)isUsageLoading {
	return [self.handler isUsageLoading];
}

- (NSString *)resetFooter {
	return [self.handler resetFooter];
}

- (void)resetUsageWithCompletion:(void (^)(BOOL success))completion {
	[self.handler resetUsageWithCompletion:completion];
}

- (void)retryPressed {
	[self.handler retryPressed];
}

@end

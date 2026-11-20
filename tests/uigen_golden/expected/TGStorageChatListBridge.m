#import "TGStorageChatListBridge.h"
#import "TGStorageChatFields.h"

@implementation TGStorageChatListItem

@end

@implementation TGStorageChatListBridge

- (TGStorageChatContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (NSDictionary *model in self.models) {
		TGStorageChatListItem *item = [[TGStorageChatListItem alloc] init];
		item.model = model;
		item.detail = TGStorageChatTypeSize(model[@"size"]);
		item.rowId = (NSInteger)position;
		item.title = TGStorageChatTypeTitle(model[@"title"]);
		[items addObject:item];
		position++;
	}
	TGStorageChatContent *content = [[TGStorageChatContent alloc] init];
	content.typeRows = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGStorageChatListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (BOOL)cacheIsLoading {
	return [self.handler cacheIsLoading];
}

- (BOOL)cacheLoadFailed {
	return [self.handler cacheLoadFailed];
}

- (BOOL)canClear {
	return [self.handler canClear];
}

- (NSString *)fileCountText {
	return [self.handler fileCountText];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (BOOL)showsStatistics {
	return [self.handler showsStatistics];
}

- (NSString *)sizeText {
	return [self.handler sizeText];
}

- (void)clearCacheWithCompletion:(void (^)(BOOL success))completion {
	[self.handler clearCacheWithCompletion:completion];
}

- (void)retryPressed {
	[self.handler retryPressed];
}

@end

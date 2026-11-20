#import "TGAutoDownloadListBridge.h"
#import "TGAutoDownloadFields.h"

@implementation TGAutoDownloadListItem

@end

@implementation TGAutoDownloadListBridge

- (TGAutoDownloadContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (NSString *model in self.models) {
		TGAutoDownloadListItem *item = [[TGAutoDownloadListItem alloc] init];
		item.model = model;
		item.detail = TGAutoDownloadNetworkDetail(model);
		item.network = TGAutoDownloadNetworkKind(model);
		item.title = TGAutoDownloadNetworkTitle(model);
		[items addObject:item];
	}
	TGAutoDownloadContent *content = [[TGAutoDownloadContent alloc] init];
	content.networks = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGAutoDownloadListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGAutoDownloadItem>)item {
	[self.handler selectModel:((TGAutoDownloadListItem *)item).model];
}

- (BOOL)useLessDataForCalls {
	return [self.handler useLessDataForCalls];
}

- (void)setUseLessDataForCalls:(BOOL)value {
	[self.handler setUseLessDataForCalls:value];
}

@end

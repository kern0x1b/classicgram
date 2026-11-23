#import "TGPremiumListListBridge.h"
#import "TGPremiumListFields.h"

@implementation TGPremiumListListItem

@end

@implementation TGPremiumListListBridge

- (TGPremiumListContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	NSUInteger position = 0;
	for (NSDictionary *model in self.models) {
		TGPremiumListListItem *item = [[TGPremiumListListItem alloc] init];
		item.model = model;
		item.detail = TGPremiumListDetail(model[@"detail"]);
		item.isLevel = TGPremiumListIsLevel(model[@"kind"]);
		item.isLoadMore = TGPremiumListIsLoadMore(model[@"kind"]);
		item.isPlain = TGPremiumListIsPlain(model[@"kind"]);
		item.isTappable = TGPremiumListIsTappable(model[@"kind"]);
		item.position = (long long)position;
		item.title = TGPremiumListTitle(model[@"title"]);
		[items addObject:item];
		position++;
	}
	TGPremiumListContent *content = [[TGPremiumListContent alloc] init];
	content.rows = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGPremiumListListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGPremiumListItem>)item {
	[self.handler selectModel:((TGPremiumListListItem *)item).model];
}

- (NSString *)screenTitle {
	return [self.handler screenTitle];
}

- (NSString *)statusText {
	return [self.handler statusText];
}

- (BOOL)isLoadingWithoutRows {
	return [self.handler isLoadingWithoutRows];
}

@end

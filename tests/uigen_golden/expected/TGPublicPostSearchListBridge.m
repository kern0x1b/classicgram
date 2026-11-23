#import "TGPublicPostSearchListBridge.h"
#import "TGPublicPostRowModel.h"

@implementation TGPublicPostSearchListItem

@end

@implementation TGPublicPostSearchListBridge

- (TGPublicPostSearchContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.models.count];
	for (TGPublicPostRowModel *model in self.models) {
		TGPublicPostSearchListItem *item = [[TGPublicPostSearchListItem alloc] init];
		item.model = model;
		item.detail = model.detail;
		item.identifier = model.identifier;
		item.title = model.title;
		[items addObject:item];
	}
	TGPublicPostSearchContent *content = [[TGPublicPostSearchContent alloc] init];
	content.posts = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self.handler loadModelsWithCompletion:^(NSArray *models, NSError *error) {
		TGPublicPostSearchListBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = error != nil;
		strongSelf.models = error ? nil : models;
		completion(error);
	}];
}

- (void)selectItem:(id<TGPublicPostSearchItem>)item {
	[self.handler selectModel:((TGPublicPostSearchListItem *)item).model];
}

- (NSString *)statusText {
	return [self.handler statusText];
}

- (NSString *)paidSearchTitle {
	return [self.handler paidSearchTitle];
}

- (BOOL)showsPaidSearch {
	return [self.handler showsPaidSearch];
}

- (BOOL)canLoadMore {
	return [self.handler canLoadMore];
}

- (BOOL)isLoading {
	return [self.handler isLoading];
}

- (void)loadMorePosts {
	[self.handler loadMorePosts];
}

- (void)paidSearchPressed {
	[self.handler paidSearchPressed];
}

- (void)queryChanged:(NSString *)value {
	[self.handler queryChanged:value];
}

- (void)runSearch {
	[self.handler runSearch];
}

@end
